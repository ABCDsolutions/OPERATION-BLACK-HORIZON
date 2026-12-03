extends TestCase
## Vertical slice "Valle Seco" (M7): the generated valley map, its
## population, civilians' panic and the "Operación Valle Seco" mission.

const MISSION := preload("res://resources/missions/operacion_valle_seco.tres")

var scene: Node3D
var player: PlayerController
var mm: MissionManager
var reports: Array[MissionReport] = []


func before_each() -> void:
	reports.clear()


func _load(use_seed: int) -> void:
	MissionManager.request(MISSION, use_seed)
	scene = load("res://scenes/maps/valley.tscn").instantiate()
	player = scene.get_node("Player") as PlayerController
	player.input_enabled = false
	tree.root.add_child(scene)
	await physics_frames(3)
	mm = scene.get_node("MissionManager") as MissionManager
	mm.finished.connect(func(r: MissionReport) -> void: reports.append(r))
	player.equipment.health.max_health = 1.0e6
	player.equipment.health.health = 1.0e6


func after_each() -> void:
	MissionManager.clear_requests()
	if scene:
		scene.queue_free()
	scene = null
	await tree.process_frame


func _npcs() -> Array[NpcAgent]:
	var out: Array[NpcAgent] = []
	for n in tree.get_nodes_in_group("npc"):
		out.append(n as NpcAgent)
	return out


func _civilians() -> Array[NpcAgent]:
	var out: Array[NpcAgent] = []
	for n in _npcs():
		if n.is_civilian():
			out.append(n)
	return out


func _teleport(anchor_name: String) -> void:
	player.global_position = mm.anchor(anchor_name).global_position + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO


func _kill(npcs: Array[NpcAgent]) -> void:
	for n in npcs:
		if not n.is_dead:
			n.health.apply_damage(1000.0, HealthComponent.Zone.TORSO)


func test_valley_population_and_anchors() -> void:
	await _load(1)
	assert_true(mm.running, "mission started on the valley")
	assert_eq(mm.missing_anchors(MISSION).size(), 0, "valley has every anchor")
	var hostiles := 0
	var squad := 0
	for n in _npcs():
		if n.identity.faction == Factions.PLAYER_FACTION:
			squad += 1
		elif not n.is_civilian():
			hostiles += 1
	assert_eq(hostiles, 12, "twelve militia")
	assert_eq(_civilians().size(), 5, "five civilians")
	assert_eq(squad, 3, "three squad members")
	assert_true(tree.get_nodes_in_group("refuge").size() >= 4, "refuges for civilians")
	var nav := scene.get_node("Navigation") as NavigationRegion3D
	assert_true(nav.navigation_mesh.get_polygon_count() > 100, "baked navmesh")
	for c in _civilians():
		assert_eq(c.identity.weapon, null, "civilians are unarmed")


func test_insertion_is_quiet() -> void:
	await _load(2)
	await physics_frames(600)
	assert_false(mm.detected, "nobody spots the team in its first 10 s at the insertion point")
	assert_true(mm.running)


func test_gunshot_panics_civilians_towards_refuge() -> void:
	await _load(3)
	var halim := scene.get_node("Civilians/Halim") as NpcAgent
	var start := halim.global_position
	player.global_position = Vector3(0, 0.1, 195)
	NoiseEvents.gunshot(player, 1.0)
	await physics_frames(2)
	assert_false(halim.is_panicking(halim.clock), "a shot 170 m away does not panic the village")
	player.global_position = start + Vector3(20, 0.1, 10)
	NoiseEvents.gunshot(player, 1.0)
	await physics_frames(2)
	assert_true(halim.is_panicking(halim.clock), "a nearby shot does")
	await physics_frames(240)
	assert_eq(halim.brain.current_name(), "Refugiarse")
	var refuge := PanicBehavior.pick_refuge(halim)
	assert_true(halim.global_position.distance_to(refuge) < 2.0, "reached a refuge")
	var away := (start - halim.danger_position).normalized()
	assert_true((refuge - start).normalized().dot(away) > -0.3 or refuge.distance_to(start) < 4.0,
			"refuge is not towards the shooter")


func test_civilian_deaths_fail_mission() -> void:
	await _load(4)
	var civs := _civilians()
	_kill([civs[0]])
	await physics_frames(2)
	assert_eq(mm.civilians_killed, 1)
	assert_true(mm.running, "one death is a warning")
	_kill([civs[1]])
	await physics_frames(2)
	assert_eq(reports.size(), 1)
	assert_false(reports[0].success)
	assert_eq(reports[0].civilians_killed, 2)
	assert_true("civil" in reports[0].to_text().to_lower())


func test_full_run_reveals_barn_and_qrf() -> void:
	await _load(5)
	_teleport("Overlook")
	await physics_frames(30)
	assert_true(mm.state.is_done("overlook"))
	assert_false(mm.state.revealed["barn"], "barn hidden until the radio")
	_kill(mm.targets_of(MISSION.objective("village")))
	await physics_frames(10)
	assert_true(mm.state.is_done("village"))
	var radio := scene.get_node("Objective_radio") as MissionObject
	radio.interact(player.equipment)
	await physics_frames(5)
	assert_true(mm.state.is_done("radio"))
	assert_true(mm.state.revealed["barn"], "radio codes reveal the barn")
	assert_true(mm.state.revealed["farm"])
	_teleport("BarnSearch")
	await physics_frames(30)
	assert_true(mm.state.is_done("barn"))
	var qrf: Array = mm.spawned.get("qrf", [])
	assert_true(qrf.size() >= 3 and qrf.size() <= 4, "QRF arrives")
	assert_true(mm.state.is_active("exfil"))
	_teleport("Extraction")
	await physics_frames(30)
	assert_eq(reports.size(), 1)
	assert_true(reports[0].success, reports[0].to_text())
	assert_eq(reports[0].enemies_killed, 6)


func test_houses_reverb_and_soldier_gear() -> void:
	await _load(6)
	var areas := 0
	for a in scene.find_children("Reverb", "Area3D", true, false):
		if (a as Area3D).reverb_bus_enabled and (a as Area3D).reverb_bus_name == &"Interior":
			areas += 1
	assert_true(areas >= 8, "every house has interior reverb (%d)" % areas)
	var soldier := scene.get_node("Village/CheckpointVeteran") as NpcAgent
	var civ := scene.get_node("Civilians/Halim") as NpcAgent
	assert_gt(soldier.find_children("Helmet", "", true, false).size(), 0, "soldiers wear helmets")
	assert_eq(civ.find_children("Helmet", "", true, false).size(), 0, "civilians do not")


func test_vegetation_chunks_fade_by_preset() -> void:
	await _load(8)
	var small := tree.get_nodes_in_group("vegetation_small")
	var big := tree.get_nodes_in_group("vegetation")
	assert_gt(small.size(), 20, "bushes split into chunks (%d)" % small.size())
	assert_gt(big.size(), 20, "trees split into chunks")
	var saved: int = GameSettings.quality
	for q in [GameSettings.Quality.LOW, GameSettings.Quality.ULTRA]:
		GameSettings.set_quality(q)
		GameSettings.apply()
		await tree.process_frame
		var p := GameSettings.get_preset()
		assert_almost((small[0] as GeometryInstance3D).visibility_range_end, p["vegetation_distance"], 0.01)
		assert_almost((big[0] as GeometryInstance3D).visibility_range_end, p["vegetation_distance"] * 2.0, 0.01)
		assert_almost(player.camera.far, p["view_distance"], 0.01, "camera far by preset")
	GameSettings.set_quality(saved)
	GameSettings.apply()
