extends SceneTree
## Reference captures of the combat effects in the visual overhaul zone:
## bullet impacts, blood and wounds, a killed sentry, broken props and the HUD.
## Needs a renderer (not --headless):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 --fixed-fps 60 \
##       --script res://tools/capture_fx.gd -- --out=/tmp/fx [--frames=N]
## Writes <out>_1_impactos.png, _2_baja, _3_despues, _4_pared and _5_cuerpo.

var _out := "/tmp/fx"
var _scene: Node3D
var _player: PlayerController


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	_run.call_deferred()


func _run() -> void:
	_scene = (load("res://scenes/maps/slice.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	_player = _scene.get_node("Player") as PlayerController
	_player.input_enabled = false
	await _frames(20)
	# Stand in the street, looking at the militia shop (HouseE2) and its stockpile.
	_player.global_position = Vector3(3.5, 0.05, 5.0)
	_face(Vector3(12.0, 1.0, -0.5))
	# Only the shop guard stays: the rest of the militia would join the fight.
	var sentry := _scene.get_node("People/ShopGuard") as NpcAgent
	for n in _scene.get_node("People").get_children():
		if n != sentry:
			n.queue_free()
	sentry.global_position = Vector3(9.2, 0.0, 1.6)
	sentry.set_physics_process(false)
	await _frames(30)
	var eye := _player.camera.global_position
	# Wall, shutters and barrels, then the props under the awning.
	for t in [Vector3(12.0, 1.6, -1.2), Vector3(12.0, 1.9, -0.9), Vector3(12.0, 1.3, 1.3), Vector3(10.5, 0.6, -2.1),
			Vector3(11.4, 0.25, -3.8), Vector3(12.2, 0.5, 3.5),
			Vector3(5.2, 0.15, -2.0)]:
		_shoot(eye, t)
		await _frames(2)
	# The sentry takes three rounds in the torso.
	for i in 3:
		_shoot(eye, sentry.global_position + Vector3(0.05 * i, 1.25 - 0.05 * i, 0))
		await _frames(3)
	# The player has been hit too: HUD vitals, bleeding and the damage arc.
	var hp := _player.equipment.health
	hp.attacked.emit(sentry, _player.global_position + Vector3.UP * 1.2, (_player.global_position - sentry.global_position).normalized())
	hp.apply_damage(38.0, HealthComponent.Zone.TORSO)
	hp.apply_damage(14.0, HealthComponent.Zone.ARMS)
	_player.equipment.weapon.state.rounds_in_mag -= 9
	await _frames(4)
	await _save("_1_impactos")
	await _frames(150)
	await _save("_2_baja")
	await _frames(420)
	_face(Vector3(9.2, 0.0, 1.6))
	await _frames(10)
	await _save("_3_despues")
	# Close-ups: the bullet-marked wall and stockpile, then the body and its wounds.
	_player.global_position = Vector3(8.0, 0.05, 1.0)
	_face(Vector3(12.0, 1.2, -0.6))
	await _frames(10)
	await _save("_4_pared")
	_player.global_position = sentry.global_position + Vector3(-1.6, 0.05, 1.6)
	_face(sentry.global_position + Vector3(0, 0.2, 0))
	await _frames(10)
	await _save("_5_cuerpo")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _face(target: Vector3) -> void:
	var d := target - _player.camera.global_position
	_player.rotation.y = atan2(-d.x, -d.z)
	var pitch := rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	_player.look(Vector2(0, _player.get_pitch_deg() - pitch))


## Fires one rifle round from [param from] at [param to] through the real ballistics.
func _shoot(from: Vector3, to: Vector3) -> void:
	var data := _player.equipment.weapon.data
	var dir := (to - from).normalized()
	var hits := Ballistics.trace(_player.get_world_3d().direct_space_state, from, dir, data, PlayerEquipment.BULLET_MASK, [_player.get_rid()])
	for h: Dictionary in hits:
		var col: Object = h.collider
		if col is HitZone:
			(col as HitZone).apply_hit(h.damage, h.position, dir, _player)
		elif col and col.has_method("on_bullet_hit"):
			h["source"] = _player
			col.on_bullet_hit(h)
		ImpactEffects.spawn(_scene, h.position, h.normal, h.material, dir)
	_player.equipment.weapon.on_fired(1.0)


func _save(suffix: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(_out + suffix + ".png")
	print("CAPTURE %s%s.png -> %s" % [_out, suffix, error_string(err)])
