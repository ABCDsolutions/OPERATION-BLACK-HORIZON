extends TestCase
## MissionManager on the real test range with the "Ejercicio Cerrojo"
## mission: anchors, objectives, events, seeded spawns, failure and report.

const MISSION := preload("res://resources/missions/ejercicio_cerrojo.tres")

var scene: Node3D
var player: PlayerController
var mm: MissionManager
var reports: Array[MissionReport] = []
var messages: Array[String] = []


func before_each() -> void:
	reports.clear()
	messages.clear()


func _load(use_seed: int) -> void:
	MissionManager.request(MISSION, use_seed)
	scene = load("res://scenes/maps/test_range.tscn").instantiate()
	player = scene.get_node("Player") as PlayerController
	player.input_enabled = false
	tree.root.add_child(scene)
	await physics_frames(3)
	mm = scene.get_node("MissionManager") as MissionManager
	mm.finished.connect(func(r: MissionReport) -> void: reports.append(r))
	mm.message.connect(func(t: String) -> void: messages.append(t))
	# Keep the enemy post from shooting the test player: the facts under
	# test are the mission's, not the fight's.
	player.equipment.health.max_health = 1.0e6
	player.equipment.health.health = 1.0e6


func after_each() -> void:
	MissionManager.clear_requests()
	if scene:
		scene.queue_free()
	scene = null
	await tree.process_frame


func _teleport(anchor_name: String) -> void:
	player.global_position = mm.anchor(anchor_name).global_position + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO


func _kill(npcs: Array[NpcAgent]) -> void:
	for n in npcs:
		if not n.is_dead:
			n.health.apply_damage(1000.0, HealthComponent.Zone.TORSO)


func test_mission_starts_on_range() -> void:
	await _load(1234)
	assert_true(mm.running, "requested mission started")
	assert_eq(mm.seed_value, 1234)
	assert_eq(mm.missing_anchors(MISSION).size(), 0, "the range has every anchor")
	assert_true(mm.state.is_active("observe"))
	assert_false(mm.state.is_active("exfil"), "extraction locked")
	assert_true(scene.has_node("Objective_intel"), "intel case placed")
	assert_true(mm._fired_timers.has(MISSION.events[0]), "start radio event fired")
	assert_false(is_nan(mm.objective_heading()), "compass marker has a target")


func test_full_run_succeeds_and_reports() -> void:
	await _load(77)
	_teleport("Overwatch")
	await physics_frames(30)
	assert_true(mm.state.is_done("observe"))
	assert_true(mm.state.is_done("unseen"), "got there undetected (teleported)")
	var case_node := scene.get_node("Objective_intel") as MissionObject
	case_node.interact(player.equipment)
	await physics_frames(5)
	assert_true(mm.state.is_done("intel"))
	assert_eq(mm.spawned.get("qrf", []).size() >= 2, true, "reinforcements spawned")
	var garrison := mm.targets_of(MISSION.objective("clear"))
	assert_eq(garrison.size(), 4)
	_kill(garrison)
	await physics_frames(20)
	assert_true(mm.state.is_done("clear"))
	assert_true(mm.state.is_active("exfil"))
	_teleport("Extraction")
	await physics_frames(30)
	assert_eq(reports.size(), 1, "finished once")
	var r := reports[0]
	assert_true(r.success, r.to_text())
	assert_eq(r.enemies_killed, 4)
	assert_eq(r.seed_value, 77)
	assert_true("MISIÓN CUMPLIDA" in r.to_text())


func test_same_seed_same_reinforcements() -> void:
	var runs := []
	for s in [555, 555, 556]:
		await _load(s)
		var spawned := mm.spawn_group("qrf")
		var sig: Array = []
		for n in spawned:
			sig.append([n.identity.id, n.global_position.snapped(Vector3(0.01, 0.01, 0.01))])
		runs.append(sig)
		MissionManager.clear_requests()
		scene.queue_free()
		scene = null
		await tree.process_frame
	assert_eq(str(runs[0]), str(runs[1]), "same seed → same soldiers in the same places")
	assert_true(str(runs[0]) != str(runs[2]), "another seed varies")


func test_detection_fails_stealth_objective_only() -> void:
	await _load(9)
	var guard := mm.targets_of(MISSION.objective("clear"))[0]
	guard.spotted.emit(guard, player)
	await physics_frames(2)
	assert_eq(mm.state.status["unseen"], MissionState.Status.FAILED)
	assert_true(mm.running, "a secondary objective does not end the mission")
	assert_true(mm.detected)


func test_player_death_fails_mission() -> void:
	await _load(10)
	player.equipment.health.max_health = 100.0
	player.equipment.health.health = 100.0
	player.equipment.health.apply_damage(500.0, HealthComponent.Zone.TORSO)
	await physics_frames(2)
	assert_eq(reports.size(), 1)
	assert_false(reports[0].success)
	assert_eq(reports[0].failure_reason, "Has caído en combate")


func test_squad_losses_fail_mission() -> void:
	await _load(11)
	var sq := player.get_node("Squad") as Squad
	_kill([sq.members[0], sq.members[1]])
	await physics_frames(2)
	assert_eq(reports.size(), 1)
	assert_eq(reports[0].squad_losses, 2)
	assert_false(reports[0].success)


func test_free_range_has_no_mission() -> void:
	MissionManager.clear_requests()
	scene = load("res://scenes/maps/test_range.tscn").instantiate()
	(scene.get_node("Player") as PlayerController).input_enabled = false
	tree.root.add_child(scene)
	await physics_frames(3)
	assert_false((scene.get_node("MissionManager") as MissionManager).running)
