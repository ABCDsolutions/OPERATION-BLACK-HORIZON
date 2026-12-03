extends TestCase
## M4 senses in a physics world: sight (cone, distance, walls, posture),
## hearing (footsteps, gunshots, walls), near misses, search of the last
## known position, and navigation around obstacles.

const NPC := preload("res://scenes/npc/npc.tscn")
const PLAYER := preload("res://scenes/player/player.tscn")
const VET := preload("res://resources/npc/dorrak_militia_veteran.tres")
const RIFLE := preload("res://resources/npc/dorrak_militia_rifleman.tres")

var world: Node3D
var player: PlayerController


func before_each() -> void:
	world = Node3D.new()
	tree.root.add_child(world)
	_box(Vector3(300, 1, 300), Vector3(0, -0.5, 0))
	player = PLAYER.instantiate()
	player.input_enabled = false
	player.config = player.config.duplicate()
	world.add_child(player)
	player.global_position = Vector3(0, 0.05, 140)
	# The player is only a target here: keep it alive through return fire.
	player.equipment.health.max_health = 1.0e6
	player.equipment.health.health = 1.0e6
	await physics_frames(5)


func after_each() -> void:
	world.queue_free()
	await tree.process_frame


func _box(size: Vector3, pos: Vector3, parent: Node = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	(parent if parent else world).add_child(body)
	body.global_position = pos
	return body


## NPCs face north (-Z) when spawned.
func _npc(identity: NpcIdentity, pos: Vector3) -> NpcAgent:
	var n: NpcAgent = NPC.instantiate()
	n.identity = identity
	n.name = "%s_%d" % [identity.id, world.get_child_count()]
	n.rng_seed = 99
	world.add_child(n)
	n.global_position = pos
	return n


func _seconds(s: float) -> void:
	await physics_frames(int(s * 60.0))


func _place_player(pos: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	await physics_frames(3)


func test_sees_player_in_the_open() -> void:
	await _place_player(Vector3(0, 0.05, -25))
	var n := _npc(VET, Vector3(0, 0.05, 0))
	await _seconds(0.4)
	assert_true(n.threat(n.clock) == null, "detection is not instant at 25 m")
	await _seconds(3.6)
	var t := n.threat(n.clock)
	assert_true(t != null and t.certainty >= 0.99, "confirmed the player")
	assert_lt(t.position.distance_to(player.global_position), 0.5, "knows exactly where (in view)")
	assert_true(n.brain.current_name() in ["Atacar", "Cubrirse"], n.brain.current_name())


func test_wall_blocks_sight() -> void:
	await _place_player(Vector3(0, 0.05, -12))
	_box(Vector3(6, 3, 0.5), Vector3(0, 1.5, -6))
	var n := _npc(VET, Vector3(0, 0.05, 0))
	await _seconds(5.0)
	assert_eq(n.memory.contacts.size(), 0, "nothing seen through a wall")
	assert_gt(n.vision.rays_cast, 0, "but it did look")


func test_cannot_see_behind() -> void:
	await _place_player(Vector3(0, 0.05, 10))
	var n := _npc(VET, Vector3(0, 0.05, 0))
	await _seconds(4.0)
	assert_eq(n.memory.contacts.size(), 0)


func test_prone_far_is_much_harder_to_spot() -> void:
	await _place_player(Vector3(0, 0.05, -70))
	player.request_stance(MovementConfig.Stance.PRONE)
	var a := _npc(RIFLE, Vector3(0, 0.05, 0))
	await _seconds(3.0)
	var prone_level := a.vision.level_of(player)
	a.queue_free()
	player.request_stance(MovementConfig.Stance.STAND)
	await _seconds(1.0)
	var b := _npc(RIFLE, Vector3(0, 0.05, 0))
	await _seconds(3.0)
	var stand_level := b.vision.level_of(player)
	assert_lt(prone_level, PerceptionConfig.new().suspicion_threshold, "prone at 70 m: not even suspicious after 3 s (%.2f)" % prone_level)
	assert_gt(stand_level, prone_level * 2.0, "standing at 70 m is spotted much faster (%.2f)" % stand_level)


func test_hears_sprint_but_not_slow_walk() -> void:
	await _place_player(Vector3(0, 0.05, 20))  # behind the NPC
	var n := _npc(VET, Vector3(0, 0.05, 0))
	await _seconds(0.3)
	NoiseEvents.footstep(player, player.global_position, player.config.footstep_loudness(MovementConfig.Stance.STAND, true, false))
	await _seconds(0.3)
	assert_eq(n.memory.contacts.size(), 0, "slow walk at 20 m is silent")
	NoiseEvents.footstep(player, player.global_position, player.config.footstep_loudness(MovementConfig.Stance.STAND, false, true))
	await _seconds(0.3)
	var t := n.threat(n.clock)
	assert_true(t != null, "sprint at 20 m is heard")
	assert_lt(t.certainty, 0.55, "a footstep is a cue, not a confirmed enemy")
	await _seconds(1.0)
	# It turns towards the noise: investigates, or sees the player and engages.
	assert_true(n.brain.current_name() in ["Investigar", "Atacar", "Cubrirse"], n.brain.current_name())


func test_real_footsteps_reach_npc() -> void:
	await _place_player(Vector3(0, 0.05, 12))
	var n := _npc(RIFLE, Vector3(0, 0.05, 0))
	await _seconds(0.3)
	player.intent.move = Vector2(0, 1)  # run away south, behind the NPC
	player.intent.sprint = true
	await _seconds(1.5)
	player.intent.move = Vector2.ZERO
	assert_true(n.threat(n.clock) != null, "heard the player's real footsteps")


func test_wall_muffles_footsteps() -> void:
	var loud := player.config.footstep_loudness(MovementConfig.Stance.STAND, false, false)  # jog
	await _place_player(Vector3(0, 0.05, 12))
	var open := _npc(VET, Vector3(0, 0.05, 0))
	var walled := _npc(VET, Vector3(40, 0.05, 0))
	_box(Vector3(6, 3, 0.5), Vector3(40, 1.5, 6))
	await _seconds(0.3)
	NoiseEvents.footstep(player, player.global_position, loud)
	player.global_position = Vector3(40, 0.05, 12)
	await physics_frames(2)
	NoiseEvents.footstep(player, player.global_position, loud)
	await _seconds(0.2)
	assert_true(open.threat(open.clock) != null, "jogging at 12 m heard in the open")
	assert_true(walled.threat(walled.clock) == null, "not through a wall")


func test_gunshot_heard_far_and_investigated() -> void:
	await _place_player(Vector3(0, 0.05, 120))
	var n := _npc(RIFLE, Vector3(0, 0.05, -30))
	await _seconds(0.3)
	NoiseEvents.gunshot(player)
	await _seconds(1.5)
	var t := n.threat(n.clock)
	assert_true(t != null, "gunshot at 150 m heard")
	assert_lt(t.position.distance_to(player.global_position), 30.0, "rough direction")
	assert_eq(n.brain.current_name(), "Investigar")
	var start := n.global_position
	await _seconds(3.0)
	assert_gt(n.global_position.distance_to(start), 3.0, "heading there")


func test_near_miss_suppresses() -> void:
	await _place_player(Vector3(0, 0.05, 60))
	var n := _npc(RIFLE, Vector3(0, 0.05, 0))
	await _seconds(0.3)
	var stress := n.emotion.stress
	NoiseEvents.bullet(player, player.global_position + Vector3.UP * 1.6, Vector3(1.2, 1.4, -100))
	await _seconds(0.2)
	assert_gt(n.emotion.stress, stress, "stress from the crack")
	assert_true(n.recently_suppressed(1.0))
	assert_true(n.threat(n.clock) != null, "knows roughly where it came from")
	var far := _npc(RIFLE, Vector3(20, 0.05, 0))
	await _seconds(0.3)
	NoiseEvents.bullet(player, player.global_position + Vector3.UP * 1.6, Vector3(1.2, 1.4, -100))
	assert_false(far.recently_suppressed(1.0), "bullet 19 m away does not suppress")


func test_searches_last_known_position() -> void:
	await _place_player(Vector3(0, 0.05, -20))
	var n := _npc(VET, Vector3(0, 0.05, 0))
	await _seconds(3.0)
	var t := n.threat(n.clock)
	assert_true(t != null and t.certainty >= 0.99, "saw the player")
	var last_known := player.global_position
	# The player slips away behind a wall; the NPC keeps the old position.
	_box(Vector3(80, 3, 0.5), Vector3(0, 1.5, -40))
	await _place_player(Vector3(30, 0.05, -50))
	n.weapon_state.rounds_in_mag = 0  # no point spraying the empty spot
	n.weapon_state.chambered = false
	await _seconds(9.0)
	t = n.threat(n.clock)
	assert_true(t == null or t.position.distance_to(last_known) < 3.0, "did not learn the new position by magic")
	assert_lt(n.global_position.distance_to(last_known), 9.0, "went to search where it last saw the player")


func test_notices_dead_ally() -> void:
	var dead := _npc(RIFLE, Vector3(0, 0.05, -20))
	var n := _npc(RIFLE, Vector3(0, 0.05, 0))
	await _seconds(0.3)
	dead.is_dead = true  # quietly: no radio, only what n can see
	await _seconds(1.0)
	var t := n.threat(n.clock)
	assert_true(t != null, "a comrade's body is suspicious")
	assert_lt(t.position.distance_to(dead.global_position), 1.0)


func test_navigates_around_wall() -> void:
	var region := NavigationRegion3D.new()
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	region.navigation_mesh = nm
	world.add_child(region)
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0), region)
	_box(Vector3(14, 3, 0.6), Vector3(0, 1.5, -5), region)
	region.bake_navigation_mesh(false)
	await physics_frames(5)
	var n := _npc(RIFLE, Vector3(0, 0.05, 0))
	await _seconds(1.5)
	assert_true(n.uses_navigation(), "picked up the navmesh")
	n.brain.switch_to(n, null)
	n.think_interval = 1000.0
	n._think_left = 1000.0
	n.move_to(Vector3(0, 0, -10), NpcAgent.Pace.JOG)
	var reached := false
	for i in 40:
		await _seconds(0.5)
		if n.has_arrived():
			reached = true
			break
	assert_true(reached and not n.move_failed, "arrived")
	assert_lt(n.global_position.distance_to(Vector3(0, 0, -10)), 1.5, "behind the wall")
