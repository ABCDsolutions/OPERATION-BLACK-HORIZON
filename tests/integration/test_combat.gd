extends TestCase
## Firing, damage, penetration, reload, interaction and injuries with the
## real player scene and physics.

const PLAYER := preload("res://scenes/player/player.tscn")
const DUMMY := preload("res://scenes/props/target_dummy.tscn")
const DMR := preload("res://resources/weapons/dmr30_halcon.tres")
const CX := preload("res://resources/weapons/cx11_lince.tres")
const AR := preload("res://resources/weapons/ar_k7_kestrel.tres")

var world: Node3D
var player: PlayerController
var eq: PlayerEquipment


func before_each() -> void:
	world = Node3D.new()
	tree.root.add_child(world)
	_box(Vector3(400, 1, 400), Vector3(0, -0.5, 0))
	player = PLAYER.instantiate()
	player.input_enabled = false
	player.config = player.config.duplicate()
	world.add_child(player)
	player.global_position = Vector3(0, 0.05, 0)
	eq = player.equipment
	eq.rng.seed = 7
	await physics_frames(10)


func after_each() -> void:
	world.queue_free()
	await tree.process_frame


func _box(size: Vector3, pos: Vector3, material := "") -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	if material != "":
		body.set_meta("material", material)
	world.add_child(body)
	body.global_position = pos
	return body


func _dummy(pos: Vector3) -> TargetDummy:
	var d: TargetDummy = DUMMY.instantiate()
	world.add_child(d)
	d.global_position = pos
	return d


## Points the camera at a world position (player stays still).
func _aim_at(target: Vector3) -> void:
	var cam := player.camera.global_position
	var flat := Vector3(target.x - cam.x, 0, target.z - cam.z)
	player.rotation.y = atan2(-flat.x, -flat.z)
	var pitch := rad_to_deg(atan2(target.y - cam.y, flat.length()))
	player.look(Vector2(0, player.get_pitch_deg() - pitch))


func _ads() -> void:
	player.intent.aim = true
	await physics_frames(30)


func _shoot_once() -> void:
	player.intent.fire = true
	await physics_frames(1)
	player.intent.fire = false
	await physics_frames(2)


func test_player_has_gear() -> void:
	assert_true(eq != null, "equipment present")
	assert_true(eq.weapon != null, "starts with a weapon")
	assert_eq(eq.weapon.data.id, "ar_k7")
	assert_eq(eq.inventory.magazine_count("K5"), 4, "5 magazines, one loaded")
	assert_almost(player.config.load_kg, eq.inventory.total_weight() + 0.15 + 30 * 0.012, 0.01, "load = pouches + loaded weapon")
	assert_true(eq.health != null)


func test_aimed_shot_hits_torso() -> void:
	var d := _dummy(Vector3(0, 0, -20))
	await physics_frames(2)
	_aim_at(Vector3(0, 1.16, -20))
	await _ads()
	await _shoot_once()
	assert_eq(d.hits, 1, "one hit registered")
	assert_lt(d.health.health, 100.0)
	assert_false(d.is_down())
	assert_eq(eq.weapon.state.total_rounds(), 29)


func test_headshot_knocks_down() -> void:
	var d := _dummy(Vector3(0, 0, -20))
	await physics_frames(2)
	_aim_at(Vector3(0, 1.62, -20))
	await _ads()
	await _shoot_once()
	assert_true(d.is_down(), "head shot drops the dummy")


func test_auto_fire_spends_ammo_and_climbs() -> void:
	player.intent.fire_mode = true
	await physics_frames(2)
	assert_eq(eq.weapon.state.fire_mode(), WeaponData.FireMode.AUTO)
	var pitch0 := player.get_pitch_deg()
	player.intent.fire = true
	await physics_frames(30)
	player.intent.fire = false
	assert_almost(eq.weapon.state.total_rounds(), 30 - 6, 1.01)
	assert_gt(player.get_pitch_deg(), pitch0 + 1.0, "recoil climbs")
	var climbed := player.get_pitch_deg()
	await physics_frames(60)
	assert_lt(player.get_pitch_deg(), climbed, "partial recoil recovery")
	assert_gt(player.get_pitch_deg(), pitch0, "recovery is not total")
	assert_gt(eq.shots_fired, 4)


func test_reload_through_intent() -> void:
	player.intent.fire = true
	await physics_frames(1)
	player.intent.fire = false
	await physics_frames(1)
	player.intent.reload = true
	await physics_frames(2)
	assert_true(eq.weapon.state.is_reloading)
	await physics_frames(int(AR.reload_time * 60) + 5)
	assert_false(eq.weapon.state.is_reloading)
	assert_eq(eq.weapon.state.total_rounds(), 31)
	assert_eq(eq.inventory.magazine_count("K5"), 4, "partial magazine kept")


func test_cannot_fire_while_sprinting() -> void:
	player.intent.move = Vector2(0, -1)
	player.intent.sprint = true
	await physics_frames(40)
	assert_true(player.is_sprinting)
	player.intent.fire = true
	await physics_frames(5)
	player.intent.fire = false
	assert_eq(eq.shots_fired, 0)


func test_aiming_zooms_and_slows() -> void:
	await _ads()
	assert_true(eq.is_aiming)
	assert_almost(player.fov_multiplier, 1.0 / AR.ads_zoom, 0.01)
	assert_lt(player.speed_multiplier, 1.0)
	assert_false(player.sprint_allowed)


func test_penetration_wood_vs_concrete() -> void:
	_box(Vector3(3, 3, 0.05), Vector3(-5, 1.5, -10), "wood")
	_box(Vector3(3, 3, 0.25), Vector3(5, 1.5, -10), "concrete")
	var behind_wood := _dummy(Vector3(-5, 0, -12))
	var behind_concrete := _dummy(Vector3(5, 0, -12))
	await physics_frames(3)
	var space := world.get_world_3d().direct_space_state
	var o := Vector3(-5, 1.2, 0)
	var hits := Ballistics.trace(space, o, (Vector3(-5, 1.2, -12) - o).normalized(), AR, PlayerEquipment.BULLET_MASK)
	assert_eq(hits.size(), 2, "wood then dummy")
	assert_true(hits[0].penetrated, "wood penetrated")
	assert_true(hits[1].collider is HitZone)
	assert_lt(hits[1].damage, AR.damage, "lost energy in the wood")
	o = Vector3(5, 1.2, 0)
	hits = Ballistics.trace(space, o, (Vector3(5, 1.2, -12) - o).normalized(), AR, PlayerEquipment.BULLET_MASK)
	assert_eq(hits.size(), 1, "stopped by concrete")
	assert_false(hits[0].penetrated)
	assert_eq(behind_concrete.hits + behind_wood.hits, 0, "trace alone does not apply damage")


func test_bullet_drop_at_range() -> void:
	_box(Vector3(20, 20, 1), Vector3(0, 5, -300))
	await physics_frames(2)
	var space := world.get_world_3d().direct_space_state
	var hits := Ballistics.trace(space, Vector3(0, 5, 0), Vector3(0, 0, -1), AR, 1)
	assert_eq(hits.size(), 1)
	var drop: float = 5.0 - hits[0].position.y
	# ~0.37 s of flight with drag -> roughly 0.6-0.8 m of drop
	assert_gt(drop, 0.4)
	assert_lt(drop, 1.2)
	assert_lt(hits[0].speed, AR.muzzle_velocity)


func test_dmr_body_shot_beats_rifle() -> void:
	var a := _dummy(Vector3(-1, 0, -30))
	await physics_frames(2)
	eq.give_weapon(DMR, 3)
	await physics_frames(2)
	_aim_at(Vector3(-1, 1.16, -30))
	await _ads()
	await _shoot_once()
	assert_eq(a.hits, 1)
	assert_lt(a.health.health, 100.0 - AR.damage, "DMR hits harder than the rifle")


func test_door_interaction() -> void:
	var hinge := Node3D.new()
	world.add_child(hinge)
	hinge.global_position = Vector3(-0.5, 0, -1.5)
	var door := AnimatableBody3D.new()
	door.collision_layer = 1 | 16
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 2.1, 0.05)
	cs.shape = shape
	door.add_child(cs)
	door.position = Vector3(0.5, 1.05, 0)
	door.set_script(load("res://scripts/world/door.gd"))
	hinge.add_child(door)
	await physics_frames(3)
	assert_eq(eq.interaction_prompt(), "[F] Abrir puerta")
	player.intent.interact = true
	await physics_frames(60)
	assert_true(door.is_open)
	assert_gt(absf(door.get("angle")), 90.0, "door swung open")
	var body := PhysicsServer3D.body_get_state(door.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM) as Transform3D
	assert_gt(body.origin.distance_to(hinge.global_position + Vector3(0.5, 1.05, 0)), 0.5, "the collider swung with the mesh")
	assert_eq(door.get_meta("material"), "wood")


func test_rack_and_crate() -> void:
	var rack := WeaponRack.new()
	rack.weapon = CX
	world.add_child(rack)
	rack.interact(eq)
	await physics_frames(2)
	assert_eq(eq.weapon.data.id, "cx11")
	assert_eq(eq.inventory.weapons.size(), 1, "rack swaps, not adds")
	var crate := AmmoCrate.new()
	world.add_child(crate)
	eq.inventory.bandages = 0
	crate.interact(eq)
	assert_eq(eq.inventory.magazine_count("K5"), crate.magazines)
	assert_eq(eq.inventory.bandages, crate.bandages)


func test_bleeding_and_bandage() -> void:
	eq.health.apply_damage(30.0, HealthComponent.Zone.TORSO)
	assert_true(eq.health.is_bleeding())
	var bandages := eq.inventory.bandages
	player.intent.bandage = true
	await physics_frames(10)
	assert_gt(eq.bandage_left, 0.0, "bandaging")
	assert_lt(player.speed_multiplier, 0.6, "slow while bandaging")
	await physics_frames(int(eq.health.bandage_time * 60) + 5)
	assert_false(eq.health.is_bleeding())
	assert_eq(eq.inventory.bandages, bandages - 1)


func test_leg_wound_slows_player() -> void:
	eq.health.apply_damage(60.0, HealthComponent.Zone.LEGS)
	eq.health.bandage()
	player.intent.move = Vector2(0, -1)
	await physics_frames(90)
	var expected := player.config.jog_speed * player.config.load_speed_multiplier() * eq.health.leg_speed_multiplier()
	assert_almost(MovementMath.horizontal_speed(player.velocity), expected, 0.05)
	assert_lt(expected, player.config.jog_speed * player.config.load_speed_multiplier())


func test_fall_damage_from_height() -> void:
	player.global_position = Vector3(0, 8.0, 0)
	player.velocity = Vector3.ZERO
	await physics_frames(120)
	assert_true(player.is_on_floor())
	assert_lt(eq.health.health, 100.0, "8 m fall hurts")
	assert_false(eq.health.is_dead, "but is survivable")


func test_death_disables_player() -> void:
	eq.health.apply_damage(500.0, HealthComponent.Zone.TORSO)
	await physics_frames(2)
	assert_false(player.alive)
	player.intent.move = Vector2(0, -1)
	player.intent.fire = true
	await physics_frames(30)
	assert_almost(MovementMath.horizontal_speed(player.velocity), 0.0, 0.01)
	assert_eq(eq.shots_fired, 0)
