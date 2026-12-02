extends TestCase
## The player's fire team: orders, formation, rules of engagement, callouts,
## friendly fire discipline and medical care. Orders are weighed by each
## member's brain, so a member under fire still takes cover.

const NPC := preload("res://scenes/npc/npc.tscn")
const PLAYER := preload("res://scenes/player/player.tscn")
const IVEK := preload("res://resources/npc/horizon_ivek.tres")
const FERREIRA := preload("res://resources/npc/horizon_ferreira.tres")
const OKAFOR := preload("res://resources/npc/horizon_okafor.tres")
const RIFLE := preload("res://resources/npc/dorrak_militia_rifleman.tres")

var world: Node3D
var player: PlayerController
var squad: Squad
var team: Array[NpcAgent] = []
var calls: Array[String] = []


func before_each() -> void:
	world = Node3D.new()
	tree.root.add_child(world)
	_box(Vector3(300, 1, 300), Vector3(0, -0.5, 0))
	player = PLAYER.instantiate()
	player.input_enabled = false
	player.config = player.config.duplicate()
	world.add_child(player)
	player.global_position = Vector3(0, 0.05, 0)
	team.clear()
	calls.clear()
	var i := 0
	for id: NpcIdentity in [IVEK, FERREIRA, OKAFOR]:
		team.append(_npc(id, Vector3(-3 + i * 3, 0.05, 4), true))
		i += 1
	await physics_frames(3)
	squad = player.get_node("Squad") as Squad
	squad.adopt_members()
	squad.callout.connect(func(who: String, text: String) -> void: calls.append(who + ": " + text))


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


func _npc(identity: NpcIdentity, pos: Vector3, member := false) -> NpcAgent:
	var n: NpcAgent = NPC.instantiate()
	n.identity = identity
	n.squad_member = member
	n.name = "%s_%d" % [identity.id, world.get_child_count()]
	n.rng_seed = 7 + world.get_child_count()
	world.add_child(n)
	n.global_position = pos
	return n


func _seconds(s: float) -> void:
	await physics_frames(int(s * 60.0))


func _said(fragment: String) -> bool:
	for c in calls:
		if fragment in c:
			return true
	return false


func test_members_adopted() -> void:
	assert_eq(squad.members.size(), 3)
	for m in team:
		assert_true(m.squad == squad)
	assert_eq(squad.order, Squad.Order.FOLLOW)


func test_follow_the_leader() -> void:
	player.intent.move = Vector2(0, -1)  # jog north
	await _seconds(8.0)
	player.intent.move = Vector2.ZERO
	await _seconds(5.0)
	assert_lt(player.global_position.z, -20.0, "the leader moved")
	for m in team:
		var slot := squad.slot_for(m)
		assert_lt(Vector2(m.global_position.x - slot.x, m.global_position.z - slot.z).length(), 3.0, m.name + " in its slot")
		assert_eq(m.brain.current_name(), "Seguir")


func test_hold_position() -> void:
	squad.order_hold()
	var here := squad.hold_point
	player.intent.move = Vector2(0, -1)
	await _seconds(8.0)
	player.intent.move = Vector2.ZERO
	for m in team:
		assert_lt(m.global_position.distance_to(here), 9.0, m.name + " held")
		assert_eq(m.brain.current_name(), "Mantener")


func test_move_to_point() -> void:
	var target := Vector3(25, 0, -10)
	squad.order_move_to(target)
	await _seconds(14.0)
	for m in team:
		assert_lt(m.global_position.distance_to(target), 9.0, m.name + " reached the area")
		assert_true(m.crouched, m.name + " crouches once there")


func test_takes_cover_despite_follow_order() -> void:
	_box(Vector3(3, 1.4, 0.4), Vector3(-3, 0.7, 7))
	var m := team[0]
	m.emotion.stress = 0.9
	var s := Stimulus.make(Stimulus.Kind.DAMAGE, Vector3(-3, 0, 30), 0.8)
	s.source_faction = Factions.Id.DORRAK
	m.receive_stimulus(s)
	m._last_damage = m.clock
	await _seconds(1.0)
	assert_eq(m.brain.current_name(), "Cubrirse", "own safety beats the follow order")


func test_rules_of_engagement() -> void:
	var enemy := _npc(RIFLE, Vector3(0, 0.05, -22))
	await physics_frames(2)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED  # a passive target
	squad.roe = Squad.Roe.HOLD_FIRE
	await _seconds(5.0)
	var fired := 0
	for m in team:
		fired += m.shots_fired
	assert_eq(fired, 0, "hold fire: nobody shoots")
	assert_true(_said("Contacto"), "but they call the contact")
	squad.roe = Squad.Roe.RETURN_FIRE
	await _seconds(3.0)
	for m in team:
		fired += m.shots_fired
	assert_eq(fired, 0, "return fire: not until attacked")
	squad.note_attacked()
	await _seconds(4.0)
	for m in team:
		fired += m.shots_fired
	assert_gt(fired, 0, "return fire once the squad is attacked")


func test_never_fires_through_the_leader() -> void:
	player.global_position = Vector3(0, 0.05, -6)
	for m in team:
		m.global_position = Vector3(0, 0.05, 0) + Vector3(0, 0, 3 * team.find(m))
	var enemy := _npc(RIFLE, Vector3(0, 0.05, -25))
	await physics_frames(2)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	assert_true(team[0].friendly_in_line(enemy.global_position + Vector3.UP * 1.1), "line blocked by the leader")
	assert_false(team[0].friendly_in_line(Vector3(20, 1.1, -25)), "a clear line elsewhere")
	squad.order_hold()
	await _seconds(5.0)
	assert_eq(player.equipment.health.health, 100.0, "the leader was not shot by the team")


func test_medic_treats_leader() -> void:
	var hp := player.equipment.health
	hp.health = 50.0
	hp.bleed_rate = 1.0
	squad.order_from_wheel(6)
	await _seconds(9.0)
	assert_false(hp.is_bleeding(), "bleeding stopped")
	assert_gt(hp.health, 60.0, "health restored")
	assert_false(squad.heal_requested)
	assert_true(_said("Remedio"), "the medic answered")


func test_bleeding_member_bandages_itself() -> void:
	var m := team[1]
	m.health.bleed_rate = 0.5
	await _seconds(6.0)
	assert_false(m.health.is_bleeding())


func test_member_down_is_called_out() -> void:
	team[1].body.zones[4].apply_hit(80.0, team[1].global_position + Vector3.UP * 1.6, Vector3(0, 0, -1), null)
	await _seconds(0.5)
	assert_true(team[1].is_dead)
	assert_true(_said("Brasa ha caído"), str(calls))
	assert_eq(squad.alive_members().size(), 2)
