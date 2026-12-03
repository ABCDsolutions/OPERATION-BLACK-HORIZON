class_name PlayerEquipment
extends Node
## Connects the player's body to its gear: weapon handling and firing,
## inventory and load, health effects, bandaging and interaction.
## Driven by PlayerController.physics_step after locomotion each frame.

## A bullet hit a body part (for the HUD hit marker); [param lethal] if it killed.
signal hit_confirmed(lethal: bool)
signal message(text: String)
## Gunfire noise for AI hearing (M4). Loudness 0..1.
signal gunshot(world_position: Vector3, loudness: float)
signal weapon_changed(weapon: Weapon)
signal player_died

## Bodies (1), player (2), hitboxes (3).
const BULLET_MASK := 1 | 2 | 4
## World (1) + interactables (5).
const INTERACT_MASK := 1 | 16
const INTERACT_RANGE := 2.2
const FOOTSTEPS := [
	preload("res://assets/audio/sfx/footstep_0.wav"), preload("res://assets/audio/sfx/footstep_1.wav"),
	preload("res://assets/audio/sfx/footstep_2.wav"), preload("res://assets/audio/sfx/footstep_3.wav"),
]
const BANDAGE_SFX := preload("res://assets/audio/sfx/bandage.wav")

@export var starting_weapon: WeaponData
@export var starting_magazines := 5
@export var starting_bandages := 3

var inventory := Inventory.new()
var weapon: Weapon
var health: HealthComponent
var rng := RandomNumberGenerator.new()
var bloom := 0.0
var is_aiming := false
var bandage_left := 0.0
var interact_target: Object
var shots_fired := 0

var _player: PlayerController
var _sprint_block := 0.0
var _pending_recovery := 0.0
var _fired_this_frame := false
var _since_shot := 10.0
var _foot_audio: AudioStreamPlayer3D
var _body_audio: AudioStreamPlayer3D


func _ready() -> void:
	_player = get_parent() as PlayerController
	# Children are ready before their parent; the camera exists only then.
	_player.ready.connect(_setup, CONNECT_ONE_SHOT)


func _setup() -> void:
	health = _player.get_node_or_null("HealthComponent") as HealthComponent
	rng.randomize()
	var session := BaseSession.deployed()
	if session and session.loadout.weapon:
		inventory.bandages = session.loadout.bandages
		give_weapon(session.loadout.weapon, session.loadout.magazines)
	else:
		inventory.bandages = starting_bandages
		if starting_weapon:
			give_weapon(starting_weapon, starting_magazines)
	_player.landed.connect(_on_landed)
	_player.footstep.connect(_on_footstep)
	if health:
		health.died.connect(_on_died)
	_foot_audio = AudioStreamPlayer3D.new()
	_foot_audio.volume_db = -10.0
	_foot_audio.max_polyphony = 2
	_player.add_child(_foot_audio)
	_body_audio = AudioStreamPlayer3D.new()
	_body_audio.volume_db = -6.0
	_player.add_child(_body_audio)


func _exit_tree() -> void:
	# Stop sounds explicitly: freeing a playing player can leave its playback
	# referenced by the audio server at exit.
	for a in [_foot_audio, _body_audio]:
		if a:
			a.stop()


## Adds a weapon (with magazines) and equips it, replacing the current one.
func give_weapon(data: WeaponData, magazines: int) -> void:
	if weapon:
		inventory.weapons.erase(weapon.data)
	inventory.add_weapon(data)
	if not inventory.has_magazine(data.ammo_type):
		inventory.add_magazines(data.ammo_type, magazines, data.magazine_size)
	var start_mag := inventory.take_fullest_magazine(data.ammo_type)
	_equip(data, maxi(start_mag, 0))


func _equip(data: WeaponData, rounds: int) -> void:
	if weapon:
		# Keep the loaded magazine of the weapon we put down.
		inventory.store_magazine(weapon.data.ammo_type, weapon.state.total_rounds(), weapon.data.magazine_size)
		weapon.queue_free()
	weapon = Weapon.new()
	weapon.setup(data, rounds)
	var holder := _player.camera.get_node_or_null("WeaponHolder")
	(holder if holder else _player.camera).add_child(weapon)
	weapon_changed.emit(weapon)


func physics_step(delta: float) -> void:
	if health and health.is_dead:
		return
	var it := _player.intent
	_fired_this_frame = false

	if weapon:
		var st := weapon.state
		if it.fire_mode and st.data.fire_modes.size() > 1:
			st.cycle_mode()
			weapon.play_mech("fire_mode")
			message.emit("Modo: " + WeaponData.mode_name(st.fire_mode()))
		if it.reload and bandage_left <= 0.0:
			if st.start_reload(inventory):
				weapon.on_reload_started()
			elif not inventory.has_magazine(st.data.ammo_type):
				message.emit("Sin cargadores")
		if it.check_mag:
			message.emit("Cargador: %s · %d de repuesto" % [st.magazine_estimate(), inventory.magazine_count(st.data.ammo_type)])
		var was_reloading := st.is_reloading
		st.tick_reload(delta, inventory)
		if was_reloading and not st.is_reloading:
			message.emit("Cargador: " + st.magazine_estimate())
		if _player.is_sprinting:
			_sprint_block = st.data.sprint_to_fire
		else:
			_sprint_block = maxf(_sprint_block - delta, 0.0)

		is_aiming = it.aim and not _player.is_sprinting and not st.is_reloading and bandage_left <= 0.0
		weapon.aim_amount = move_toward(weapon.aim_amount, 1.0 if is_aiming else 0.0, delta / st.data.ads_time)

		var can_shoot := _sprint_block <= 0.0 and bandage_left <= 0.0 and not _player.is_sprinting
		var shots := st.update(delta, it.fire, can_shoot)
		for i in shots:
			_fire_one()
		bloom = move_toward(bloom, 0.0, st.data.bloom_recovery * delta)
		_since_shot = 0.0 if _fired_this_frame else _since_shot + delta
		# The shooter pulls the muzzle back down only after the burst ends.
		if _since_shot > 0.15 and _pending_recovery > 0.0:
			var r := minf(_pending_recovery, delta * 6.0)
			_pending_recovery -= r
			_player.look(Vector2(0.0, r))

	_update_bandage(it, delta)
	_update_player_modifiers()
	_update_interaction(it)


func _process(delta: float) -> void:
	if weapon == null or _player == null or not weapon.is_node_ready():
		return
	var wall := INTERACT_RANGE * 2.0
	var cam := _player.camera
	if cam.is_inside_tree():
		var from := cam.global_position
		var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 1.5, 1, [_player.get_rid()])
		var hit := _player.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			wall = from.distance_to(hit.position)
	var sway_mult := health.arm_sway_multiplier() if health else 1.0
	weapon.animate(delta, _player.consume_look_delta(), MovementMath.horizontal_speed(_player.velocity),
		_player.is_sprinting, _player.stamina.breathing_intensity(), sway_mult, wall)


## Current cone half-angle in degrees.
func current_spread() -> float:
	var d := weapon.data
	var s := lerpf(d.hip_spread, d.ads_spread, weapon.aim_amount)
	var speed := MovementMath.horizontal_speed(_player.velocity)
	s += d.move_spread * clampf(speed / _player.config.jog_speed, 0.0, 1.6) * lerpf(1.0, 0.5, weapon.aim_amount)
	s += bloom
	match _player.stance:
		MovementConfig.Stance.CROUCH:
			s *= 0.85
		MovementConfig.Stance.PRONE:
			s *= 0.65
	if not _player.is_on_floor():
		s += 3.0
	if health:
		s *= lerpf(1.0, health.arm_sway_multiplier(), 0.5)
	return s


func _fire_one() -> void:
	_fired_this_frame = true
	shots_fired += 1
	var d := weapon.data
	var cam := _player.camera
	var basis := cam.global_basis
	# The barrel sways relative to the view; the bullet follows the barrel.
	basis = basis.rotated(basis.y, deg_to_rad(weapon.sway_deg.x)).rotated(basis.x, deg_to_rad(weapon.sway_deg.y))
	var dir := Ballistics.spread_direction(-basis.z, current_spread(), rng)
	var space := _player.get_world_3d().direct_space_state
	var hits := Ballistics.trace(space, cam.global_position, dir, d, BULLET_MASK, [_player.get_rid()])
	var scene := _player.get_parent()
	for h: Dictionary in hits:
		var col: Object = h.collider
		if col is HitZone:
			var hz := col as HitZone
			var was_dead := hz.health != null and hz.health.is_dead
			hz.apply_hit(h.damage, h.position, dir, _player)
			hit_confirmed.emit(hz.health != null and hz.health.is_dead and not was_dead)
		elif col and col.has_method("on_bullet_hit"):
			h["source"] = _player
			col.on_bullet_hit(h)
		ImpactEffects.spawn(scene, h.position, h.normal, h.material, dir)

	# Recoil: kick the view; part of the vertical kick recovers afterwards.
	var stance_mult := 1.0
	match _player.stance:
		MovementConfig.Stance.CROUCH:
			stance_mult = 0.85
		MovementConfig.Stance.PRONE:
			stance_mult = 0.6
	var aim_mult := lerpf(1.0, 0.8, weapon.aim_amount)
	var v := d.recoil_vertical * rng.randf_range(0.85, 1.15) * stance_mult * aim_mult
	var hz := (rng.randf_range(-d.recoil_horizontal, d.recoil_horizontal) + d.recoil_horizontal_bias) * stance_mult * aim_mult
	_player.look(Vector2(hz, -v))
	_pending_recovery += v * d.recoil_recovery
	bloom += d.shot_bloom
	weapon.on_fired(v / maxf(d.recoil_vertical, 0.01))
	var end: Vector3 = hits[-1].position if not hits.is_empty() else cam.global_position + dir * minf(d.max_range, 400.0)
	NoiseEvents.bullet(_player, cam.global_position, end)
	NoiseEvents.gunshot(_player)
	gunshot.emit(cam.global_position, 1.0)


func _update_bandage(it: PlayerIntent, delta: float) -> void:
	if it.bandage and bandage_left <= 0.0 and health:
		if not health.is_bleeding():
			message.emit("No estás sangrando")
		elif inventory.bandages <= 0:
			message.emit("Sin vendas")
		else:
			bandage_left = health.bandage_time
			if weapon:
				weapon.state.cancel_reload()
			_body_audio.stream = BANDAGE_SFX
			_body_audio.play()
			message.emit("Vendando…")
	if bandage_left > 0.0:
		# Sprinting interrupts the bandage.
		if _player.is_sprinting:
			bandage_left = 0.0
			message.emit("Vendaje interrumpido")
			return
		bandage_left -= delta
		if bandage_left <= 0.0:
			bandage_left = 0.0
			inventory.use_bandage()
			health.bandage()
			message.emit("Hemorragia detenida")


func _update_player_modifiers() -> void:
	var speed := 1.0
	var legs := 0.0
	if health:
		speed *= health.leg_speed_multiplier()
		legs = health.injury[HealthComponent.Zone.LEGS]
	if is_aiming:
		speed *= 0.7
	if bandage_left > 0.0:
		speed *= 0.5
	_player.speed_multiplier = speed
	_player.sprint_allowed = not is_aiming and legs < 0.7 and bandage_left <= 0.0
	var zoom := lerpf(1.0, weapon.data.ads_zoom, weapon.aim_amount) if weapon else 1.0
	_player.fov_multiplier = 1.0 / zoom
	_player.look_multiplier = 1.0 / sqrt(zoom)
	var load := inventory.total_weight()
	if weapon:
		load += Inventory.MAG_EMPTY_KG + weapon.state.total_rounds() * float(Inventory.ROUND_KG.get(weapon.data.ammo_type, 0.015))
	_player.config.load_kg = load


func _update_interaction(it: PlayerIntent) -> void:
	interact_target = null
	var cam := _player.camera
	if not cam.is_inside_tree():
		return
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * INTERACT_RANGE, INTERACT_MASK, [_player.get_rid()])
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit.collider.has_method("interact"):
		interact_target = hit.collider
		if it.interact:
			interact_target.interact(self)


func interaction_prompt() -> String:
	if interact_target and interact_target.has_method("prompt"):
		return interact_target.prompt(self)
	return ""


func _on_landed(impact_speed: float) -> void:
	if health:
		var dealt := health.apply_fall(impact_speed)
		if dealt > 0.0:
			message.emit("Caída: pierna herida")


func _on_footstep(world_position: Vector3, loudness: float) -> void:
	NoiseEvents.footstep(_player, world_position, loudness)
	if _foot_audio == null or not _foot_audio.is_inside_tree():
		return
	_foot_audio.stream = FOOTSTEPS[rng.randi() % FOOTSTEPS.size()]
	_foot_audio.volume_db = linear_to_db(0.25 + loudness * 0.75) - 8.0
	_foot_audio.pitch_scale = rng.randf_range(0.9, 1.1)
	_foot_audio.global_position = world_position
	_foot_audio.play()


func _on_died() -> void:
	_player.alive = false
	is_aiming = false
	if weapon:
		weapon.visible = false
	var tw := _player.create_tween()
	tw.tween_property(_player.head, "position:y", 0.35, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_player.lean_pivot, "rotation:z", deg_to_rad(70.0), 0.8)
	player_died.emit()
