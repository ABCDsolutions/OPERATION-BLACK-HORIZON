extends TestCase
## Drives the real player scene with simulated intent on a physics floor.

const PLAYER := preload("res://scenes/player/player.tscn")
const S := MovementConfig.Stance

var world: Node3D
var player: PlayerController


func before_each() -> void:
	world = Node3D.new()
	tree.root.add_child(world)
	_box(Vector3(200, 1, 200), Vector3(0, -0.5, 0))
	player = PLAYER.instantiate()
	player.input_enabled = false
	player.config = player.config.duplicate()
	world.add_child(player)
	player.global_position = Vector3(0, 0.05, 0)
	await physics_frames(10)


func after_each() -> void:
	world.queue_free()
	await tree.process_frame


func _box(size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	world.add_child(body)
	body.global_position = pos
	return body


func _speed() -> float:
	return MovementMath.horizontal_speed(player.velocity)


func test_spawns_on_floor() -> void:
	assert_true(player.is_on_floor(), "player grounded after spawn")
	assert_eq(player.stance, S.STAND)


func test_acceleration_has_inertia() -> void:
	var expected := player.config.jog_speed * player.config.load_speed_multiplier()
	player.intent.move = Vector2(0, -1)
	await physics_frames(3)
	assert_gt(_speed(), 0.05, "starts moving")
	assert_lt(_speed(), expected * 0.5, "not instant")
	await physics_frames(60)
	assert_almost(_speed(), expected, 0.05, "reaches jog speed")
	assert_lt(player.global_position.z, -1.0, "moved north (-Z)")
	player.intent.move = Vector2.ZERO
	await physics_frames(2)
	assert_gt(_speed(), 0.5, "keeps momentum briefly")
	await physics_frames(40)
	assert_almost(_speed(), 0.0, 0.01, "comes to rest")


func test_sprint_faster_and_drains() -> void:
	player.intent.move = Vector2(0, -1)
	player.intent.sprint = true
	await physics_frames(90)
	assert_true(player.is_sprinting)
	assert_gt(_speed(), player.config.jog_speed, "sprint faster than jog")
	assert_lt(player.stamina.current, 100.0, "sprint drains stamina")


func test_cannot_sprint_backwards() -> void:
	player.intent.move = Vector2(0, 1)
	player.intent.sprint = true
	await physics_frames(30)
	assert_false(player.is_sprinting)


func test_crouch_lowers_capsule_and_eyes() -> void:
	var eye_before := player.head.position.y
	player.intent.crouch_toggle = true
	await physics_frames(40)
	assert_eq(player.stance, S.CROUCH)
	assert_almost(player.current_height, player.config.crouch_height, 0.001)
	assert_almost((player.collision.shape as CapsuleShape3D).height, player.config.crouch_height, 0.001)
	assert_lt(player.head.position.y, eye_before)
	player.intent.crouch_toggle = true
	await physics_frames(40)
	assert_eq(player.stance, S.STAND)
	assert_almost(player.current_height, player.config.stand_height, 0.001)


func test_cannot_stand_under_low_ceiling() -> void:
	player.intent.crouch_toggle = true
	await physics_frames(40)
	_box(Vector3(4, 0.3, 4), Vector3(0, 1.4 + 0.15, 0))  # 1.4 m clearance
	await physics_frames(2)
	player.intent.crouch_toggle = true
	await physics_frames(20)
	assert_eq(player.stance, S.CROUCH, "stays crouched under ceiling")
	assert_false(player.has_room_for(player.config.stand_height))
	assert_true(player.has_room_for(player.config.crouch_height))


func test_prone_under_crawl_gap() -> void:
	player.intent.prone_toggle = true
	await physics_frames(60)
	assert_eq(player.stance, S.PRONE)
	_box(Vector3(4, 0.3, 4), Vector3(0, 0.75 + 0.15, 0))
	await physics_frames(2)
	player.intent.prone_toggle = true
	await physics_frames(10)
	assert_eq(player.stance, S.PRONE, "no room to get up")
	player.intent.move = Vector2(0, -1)
	await physics_frames(60)
	assert_lt(_speed(), player.config.prone_speed + 0.01, "prone is slow")
	assert_gt(_speed(), 0.3, "can crawl")


func test_jump_and_land() -> void:
	var landings := []
	player.landed.connect(func(speed: float) -> void: landings.append(speed))
	var stamina_before := player.stamina.current
	player.intent.jump = true
	await physics_frames(6)
	assert_false(player.is_on_floor(), "airborne after jump")
	assert_gt(player.global_position.y, 0.1)
	await physics_frames(60)
	assert_true(player.is_on_floor(), "landed again")
	assert_eq(landings.size(), 1)
	assert_lt(player.stamina.current, stamina_before, "jump costs stamina")


func test_jump_from_crouch_stands_up() -> void:
	player.intent.crouch_toggle = true
	await physics_frames(30)
	player.intent.jump = true
	await physics_frames(3)
	assert_eq(player.stance, S.STAND)
	assert_true(player.is_on_floor(), "did not jump")


func test_footsteps_and_loudness() -> void:
	var steps := []
	player.footstep.connect(func(_p: Vector3, loud: float) -> void: steps.append(loud))
	player.intent.move = Vector2(0, -1)
	await physics_frames(120)
	var jog_steps := steps.size()
	assert_gt(jog_steps, 2, "footsteps while jogging")
	player.intent.sprint = true
	await physics_frames(90)
	assert_almost(steps[steps.size() - 1], 1.0, 0.001, "sprint footstep loudness")


func test_lean_blocked_by_wall() -> void:
	player.intent.lean = 1.0
	await physics_frames(30)
	assert_almost(player.lean_amount, 1.0, 0.01, "full lean in the open")
	player.intent.lean = 0.0
	await physics_frames(30)
	_box(Vector3(0.2, 3, 4), Vector3(0.45, 1.5, 0))  # wall just right of the player
	await physics_frames(2)
	player.intent.lean = 1.0
	await physics_frames(30)
	assert_lt(player.lean_amount, 0.9, "lean limited by wall")
	# Wall face is at x=0.35; the camera must keep a 0.15 m margin from it.
	var cam_x := player.camera.global_position.x
	assert_lt(cam_x, 0.35 - 0.15 + 0.01, "camera stays out of the wall")


func test_look_clamps_pitch() -> void:
	player.look(Vector2(0, -500))
	assert_almost(player.get_pitch_deg(), 88.0)
	player.look(Vector2(90, 0))
	assert_almost(Compass.heading_of(player), 90.0, 0.01)
