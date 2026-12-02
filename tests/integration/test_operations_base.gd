extends TestCase
## Operations base (M8): the base screen, deploying with a loadout and the
## roster, and the report coming back to the base.

const CERROJO := preload("res://resources/missions/ejercicio_cerrojo.tres")
const DMR := preload("res://resources/weapons/dmr30_halcon.tres")

var scene: Node


func before_each() -> void:
	BaseSession.save_path = "user://test_campaign.save"
	DirAccess.remove_absolute(BaseSession.save_path)
	BaseSession.current = null
	BaseSession.end_operation()


func after_each() -> void:
	MissionManager.clear_requests()
	BaseSession.end_operation()
	BaseSession.current = null
	DirAccess.remove_absolute(BaseSession.save_path)
	BaseSession.save_path = "user://campaign.save"
	if scene:
		scene.queue_free()
	scene = null
	await tree.process_frame


func test_base_screen_lists_operations_and_edits_loadout() -> void:
	scene = load("res://scenes/ui/operations_base.tscn").instantiate()
	tree.root.add_child(scene)
	await tree.process_frame
	var ops: Array = scene.get("operations")
	assert_eq(ops.size(), 2, "both operations offered")
	var weapons: Array = scene.get("weapons")
	assert_eq(weapons.size(), 3)
	var s := BaseSession.current
	assert_true(s != null, "session created")
	var before := s.loadout.weight_kg()
	scene.call("change_magazines", 3)
	assert_eq(s.loadout.magazines, 8)
	assert_gt(s.loadout.weight_kg(), before)
	scene.call("select_weapon", weapons.find(DMR))
	assert_eq(s.loadout.weapon, DMR)
	assert_eq(s.loadout.magazines, 8, "weapon change keeps the counts")
	scene.call("select_operation", ops.find(CERROJO))
	var map: String = scene.call("prepare_deploy")
	assert_eq(map, CERROJO.map)
	assert_true(BaseSession.in_operation)
	assert_eq(MissionManager.requested, CERROJO)


func _deploy_to_range() -> PlayerController:
	var s := BaseSession.ensure()
	s.loadout = Loadout.make(DMR, 3, 1)
	s.roster.apply_outcome({"horizon_ivek": "dead"})
	s.deploy(CERROJO, 31)
	scene = load("res://scenes/maps/test_range.tscn").instantiate()
	var player := scene.get_node("Player") as PlayerController
	player.input_enabled = false
	tree.root.add_child(scene)
	await physics_frames(3)
	return player


func test_deploy_applies_loadout_and_roster() -> void:
	var player := await _deploy_to_range()
	var eq := player.equipment
	assert_eq(eq.weapon.data, DMR, "chosen weapon")
	assert_eq(eq.inventory.magazine_count(DMR.ammo_type), 2, "3 magazines = 1 loaded + 2 spare")
	assert_eq(eq.inventory.bandages, 1)
	var sq := player.get_node("Squad") as Squad
	assert_eq(sq.members.size(), 2, "fallen member does not deploy")
	for m in sq.members:
		assert_true(m.identity.id != "horizon_ivek")
	var ivek_left := 0
	for n in tree.get_nodes_in_group("npc"):
		if (n as NpcAgent).identity.id == "horizon_ivek":
			ivek_left += 1
	assert_eq(ivek_left, 0)


func test_report_is_filed_at_the_base() -> void:
	var player := await _deploy_to_range()
	var mm := scene.get_node("MissionManager") as MissionManager
	var sq := player.get_node("Squad") as Squad
	var okafor: NpcAgent
	var ferreira: NpcAgent
	for m in sq.members:
		if m.identity.id == "horizon_okafor":
			okafor = m
		elif m.identity.id == "horizon_ferreira":
			ferreira = m
	okafor.health.apply_damage(1000.0, HealthComponent.Zone.TORSO)
	ferreira.health.apply_damage(50.0, HealthComponent.Zone.LEGS)
	player.equipment.health.apply_damage(5000.0, HealthComponent.Zone.TORSO)
	await physics_frames(3)
	assert_false(mm.running)
	assert_eq(mm.report.squad_status.get("horizon_okafor"), "dead")
	assert_eq(mm.report.squad_status.get("horizon_ferreira"), "wounded")
	var s := BaseSession.current
	assert_eq(s.operations_log.size(), 1, "filed once")
	assert_eq(s.roster.status("horizon_okafor"), Roster.Status.KIA)
	assert_eq(s.roster.status("horizon_ferreira"), Roster.Status.WOUNDED)
	assert_eq(s.new_arrivals.size(), 2, "two reserves replace Ivek and Okafor")
	assert_eq(s.roster.available_ids().size(), 2, "the two reserves are fit; Ferreira sits this one out")
	assert_false(s.completed.has(CERROJO.id), "a failed operation does not count")
	assert_true(BaseSession.has_save(), "autosaved after the report")
	BaseSession.current = null
	assert_true(BaseSession.load_saved())
	assert_eq(BaseSession.current.roster.status("horizon_okafor"), Roster.Status.KIA, "loaded from disk")


func test_reserves_deploy_and_locked_operation_refused() -> void:
	var s := BaseSession.ensure()
	s.roster.apply_outcome({"horizon_ivek": "dead"})
	s.new_arrivals = s.roster.reinforce(BaseSession.RESERVE_IDS)
	scene = load("res://scenes/ui/operations_base.tscn").instantiate()
	tree.root.add_child(scene)
	await tree.process_frame
	var ops: Array = scene.get("operations")
	scene.call("select_operation", 1)
	assert_eq(scene.call("prepare_deploy"), "", "Valle Seco locked until Cerrojo is accomplished")
	assert_false(BaseSession.in_operation)
	scene.queue_free()
	scene = null
	await tree.process_frame
	assert_eq(ops.size(), 2)
	var player := await _deploy_to_range()
	var sq := player.get_node("Squad") as Squad
	var ids: Array[String] = []
	for m in sq.members:
		ids.append(m.identity.id)
	assert_eq(sq.members.size(), 3, "a reserve fills the gap")
	assert_true("horizon_reserve_duarte" in ids, str(ids))
	assert_false("horizon_ivek" in ids)
	var duarte := sq.members[ids.find("horizon_reserve_duarte")]
	assert_lt(duarte.global_position.distance_to(player.global_position), 10.0, "joins next to the leader")


func test_quick_mission_ignores_base_state() -> void:
	var s := BaseSession.ensure()
	s.roster.apply_outcome({"horizon_ivek": "dead"})
	s.loadout = Loadout.make(DMR, 2, 0)
	BaseSession.end_operation()
	MissionManager.request(CERROJO, 5)
	scene = load("res://scenes/maps/test_range.tscn").instantiate()
	var player := scene.get_node("Player") as PlayerController
	player.input_enabled = false
	tree.root.add_child(scene)
	await physics_frames(3)
	assert_true(player.equipment.weapon.data != DMR, "default weapon outside the base")
	assert_eq((player.get_node("Squad") as Squad).members.size(), 3)
	assert_eq(s.operations_log.size(), 0)
