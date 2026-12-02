extends TestCase
## NPC behaviour in a physics world. Stimuli are injected by hand; the
## player waits 140 m away (beyond sight range) unless a test moves it.
## Senses themselves are covered in test_perception.gd.

const NPC := preload("res://scenes/npc/npc.tscn")
const PLAYER := preload("res://scenes/player/player.tscn")
const VET := preload("res://resources/npc/dorrak_militia_veteran.tres")
const RIFLE := preload("res://resources/npc/dorrak_militia_rifleman.tres")
const RECRUIT := preload("res://resources/npc/dorrak_militia_recruit.tres")
const IVEK := preload("res://resources/npc/horizon_ivek.tres")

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
	await physics_frames(5)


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


func _npc(identity: NpcIdentity, pos: Vector3, route: Node3D = null) -> NpcAgent:
	var n: NpcAgent = NPC.instantiate()
	n.identity = identity
	n.patrol_route = route
	n.name = "%s_%d" % [identity.id, world.get_child_count()]
	n.rng_seed = 1234
	world.add_child(n)
	n.global_position = pos
	return n


func _seconds(s: float) -> void:
	await physics_frames(int(s * 60.0))


## Simulated perception: tells the NPC exactly where the player is.
func _spot_player(n: NpcAgent) -> void:
	n.receive_stimulus(Stimulus.make(Stimulus.Kind.SIGHT, player.global_position, 1.0, player))


func test_npc_builds_itself() -> void:
	var n := _npc(VET, Vector3.ZERO)
	await _seconds(1.0)
	assert_eq(n.body.zones.size(), 5)
	assert_true(n.weapon_state != null)
	assert_eq(n.weapon_state.data.id, "ar_k7")
	assert_true(n.is_on_floor())
	assert_eq(n.brain.current_name(), "Vigilar", "no route, no threat: holds")


func test_patrols_route() -> void:
	var route := Node3D.new()
	world.add_child(route)
	for p in [Vector3(0, 0, 0), Vector3(8, 0, 0)]:
		var m := Marker3D.new()
		route.add_child(m)
		m.global_position = p
	var n := _npc(RIFLE, Vector3(0, 0.05, 0), route)
	var closest_to_b := INF
	for i in 12 * 6:
		await physics_frames(10)
		closest_to_b = minf(closest_to_b, n.global_position.distance_to(Vector3(8, 0, 0)))
	assert_eq(n.brain.current_name(), "Patrullar")
	assert_lt(closest_to_b, 1.0, "reached the second waypoint")


func test_not_omniscient() -> void:
	# Player 6 m away but behind the NPC's back, standing still and silent.
	player.global_position = Vector3(0, 0.05, 30)
	var n := _npc(VET, Vector3(0, 0.05, 24))
	await _seconds(3.0)
	assert_eq(n.memory.contacts.size(), 0, "knows nothing it did not perceive")
	assert_eq(n.shots_fired, 0)
	assert_eq(n.brain.current_name(), "Vigilar")


func test_getting_shot_reveals_shooter_and_alerts_allies() -> void:
	player.global_position = Vector3(0, 0.05, 30)  # behind both NPCs
	var n := _npc(VET, Vector3(0, 0.05, 0))
	var near := _npc(RIFLE, Vector3(12, 0.05, 0))
	var far := _npc(RIFLE, Vector3(-100, 0.05, 0))
	await _seconds(0.5)
	n.body.zones[1].apply_hit(20.0, n.global_position + Vector3.UP * 1.2, Vector3(0, 0, -1), player)
	await _seconds(1.5)
	var t := n.threat(n.clock)
	assert_true(t != null, "knows it was shot at")
	assert_lt(t.position.distance_to(player.global_position), 6.0, "roughly where the shooter is")
	assert_true(n.brain.current_name() in ["Atacar", "Cubrirse"], "reacts: " + n.brain.current_name())
	assert_true(near.threat(near.clock) != null, "ally in radio range alerted")
	assert_true(far.threat(far.clock) == null, "ally out of range not alerted")


func test_engages_and_hurts_player() -> void:
	player.global_position = Vector3(0, 0.05, 15)
	var n := _npc(VET, Vector3(0, 0.05, 0))
	await _seconds(0.5)
	for i in 16:
		_spot_player(n)
		await _seconds(0.5)
	assert_gt(n.shots_fired, 3, "fired at the player")
	assert_lt(player.equipment.health.health, 100.0, "player took hits")


func test_takes_cover_behind_wall() -> void:
	_box(Vector3(3, 1.4, 0.4), Vector3(4, 0.7, -2))
	var n := _npc(RECRUIT, Vector3(0, 0.05, 0))
	await _seconds(0.3)
	var threat_pos := Vector3(4, 0, -25)
	var spot := n.find_cover(threat_pos)
	assert_true(spot != Vector3.INF, "found cover")
	assert_true(CoverFinder.is_covered(world.get_world_3d().direct_space_state, spot, threat_pos), "spot hidden from threat")
	n.emotion.stress = 0.9
	var s := Stimulus.make(Stimulus.Kind.DAMAGE, threat_pos, 0.8)
	s.source_faction = Factions.Id.HORIZON
	n.receive_stimulus(s)
	await _seconds(5.0)
	assert_true(n.in_cover, "reached cover (behaviour %s)" % n.brain.current_name())
	assert_true(CoverFinder.is_covered(world.get_world_3d().direct_space_state, n.global_position, threat_pos), "hidden where it stopped")
	# From cover it either stays down or rises to return fire.
	assert_true(n.brain.current_name() in ["Cubrirse", "Atacar"], n.brain.current_name())


func test_broken_morale_flees() -> void:
	var n := _npc(RECRUIT, Vector3(0, 0.05, 0))
	await _seconds(0.3)
	n.emotion.morale = 0.02
	n.emotion.morale_baseline = 0.02
	var threat_pos := Vector3(0, 0, -15)
	var s := Stimulus.make(Stimulus.Kind.DAMAGE, threat_pos, 0.9)
	s.source_faction = Factions.Id.HORIZON
	n.receive_stimulus(s)
	await _seconds(4.0)
	assert_eq(n.brain.current_name(), "Huir")
	assert_gt(n.global_position.distance_to(threat_pos), 22.0, "moved away")


func test_death_lowers_ally_morale() -> void:
	var a := _npc(RIFLE, Vector3(0, 0.05, 0))
	var b := _npc(RIFLE, Vector3(6, 0.05, 0))
	await _seconds(0.5)
	var morale := b.emotion.morale
	var died := []
	a.died.connect(func(_n: NpcAgent) -> void: died.append(1))
	a.body.zones[4].apply_hit(40.0, a.global_position + Vector3.UP * 1.6, Vector3(0, 0, -1), player)
	await _seconds(0.5)
	assert_true(a.is_dead, "head shot kills")
	assert_eq(died.size(), 1)
	assert_lt(b.emotion.morale, morale, "ally morale dropped")
	assert_true(b.threat(b.clock) != null, "ally knows about the shooter")
	assert_eq(a.collision_layer, 0, "corpse does not block")


func test_reloads_when_empty() -> void:
	player.global_position = Vector3(0, 0.05, 15)
	var n := _npc(VET, Vector3(0, 0.05, 0))
	await _seconds(0.3)
	n.weapon_state.rounds_in_mag = 0
	n.weapon_state.chambered = false
	var mags := n.inventory.magazine_count("K5")
	for i in 10:
		_spot_player(n)
		await _seconds(0.5)
	assert_lt(n.inventory.magazine_count("K5"), mags, "used a magazine")
	assert_gt(n.shots_fired, 0, "kept fighting after reloading")


func test_neutral_source_is_not_a_threat() -> void:
	var sable := NpcIdentity.new()
	sable.id = "sable_test"
	sable.faction = Factions.Id.SABLE
	var other := _npc(sable, Vector3(10, 0.05, 0))
	var n := _npc(IVEK, Vector3(0, 0.05, 0))
	await _seconds(0.3)
	n.receive_stimulus(Stimulus.make(Stimulus.Kind.SIGHT, other.global_position, 1.0, other))
	await _seconds(1.0)
	assert_eq(n.memory.contacts.size(), 1)
	assert_true(n.threat(n.clock) == null, "Horizon and Sable are neutral")
	assert_eq(n.shots_fired, 0)


func test_player_hit_zones_by_height() -> void:
	var hp := player.equipment.health
	player.on_bullet_hit({"position": player.global_position + Vector3.UP * 1.75, "damage": 10.0})
	assert_almost(hp.health, 100.0 - 40.0, 0.01, "head ×4")
	player.on_bullet_hit({"position": player.global_position + Vector3.UP * 0.3, "damage": 10.0})
	assert_almost(hp.health, 60.0 - 7.0, 0.01, "legs ×0.7")
