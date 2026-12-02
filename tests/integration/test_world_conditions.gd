extends TestCase
## M9 in scenes: conditions applied to the map, NPC sight at night and with
## the torch, and seeded mission variations (conditions, variants, events).

const NPC := preload("res://scenes/npc/npc.tscn")
const PLAYER := preload("res://scenes/player/player.tscn")
const VET := preload("res://resources/npc/dorrak_militia_veteran.tres")
const VALLEY := preload("res://resources/missions/operacion_valle_seco.tres")

var world: Node3D
var scene: Node3D


func after_each() -> void:
	MissionManager.clear_requests()
	for n: Node in [world, scene]:
		if n:
			n.queue_free()
	world = null
	scene = null
	await tree.process_frame


func _open_world(c: Conditions) -> PlayerController:
	world = Node3D.new()
	tree.root.add_child(world)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(300, 1, 300)
	cs.shape = shape
	body.add_child(cs)
	world.add_child(body)
	body.position = Vector3(0, -0.5, 0)
	var wc := WorldConditions.new()
	world.add_child(wc)
	wc.apply(c)
	var player: PlayerController = PLAYER.instantiate()
	player.input_enabled = false
	world.add_child(player)
	player.global_position = Vector3(0, 0.05, -25)
	player.equipment.health.max_health = 1.0e6
	player.equipment.health.health = 1.0e6
	await physics_frames(5)
	return player


func _watcher() -> NpcAgent:
	var n: NpcAgent = NPC.instantiate()
	n.identity = VET
	n.rng_seed = 99
	world.add_child(n)
	n.global_position = Vector3(0, 0.05, 0)
	return n


func _seconds_to_confirm(n: NpcAgent, limit: float) -> float:
	var t := 0.0
	while t < limit:
		await physics_frames(6)
		t += 0.1
		var th := n.threat(n.clock)
		if th and th.certainty >= 0.99:
			return t
	return INF


func test_night_slows_detection_and_torch_gives_you_away() -> void:
	await _open_world(Conditions.make(12.0, Conditions.Weather.CLEAR))
	var day := await _seconds_to_confirm(_watcher(), 20.0)
	world.queue_free()
	world = null
	await tree.process_frame
	await _open_world(Conditions.make(0.0, Conditions.Weather.CLEAR))
	var night := await _seconds_to_confirm(_watcher(), 20.0)
	world.queue_free()
	world = null
	await tree.process_frame
	var p := await _open_world(Conditions.make(0.0, Conditions.Weather.CLEAR))
	p.set_flashlight(true)
	var torch := await _seconds_to_confirm(_watcher(), 20.0)
	assert_lt(day, 4.0, "day: spotted at 25 m within seconds (%.1f s)" % day)
	assert_gt(night, day * 2.5, "night: much later (%.1f s vs %.1f s)" % [night, day])
	assert_lt(torch, day * 1.5, "a lit torch is as visible as daylight (%.1f s)" % torch)


func test_fog_hides_beyond_visibility() -> void:
	var p := await _open_world(Conditions.make(12.0, Conditions.Weather.FOG))
	p.global_position = Vector3(0, 0.05, -95)
	var n := _watcher()
	await physics_frames(300)
	assert_eq(n.vision.max_level(), 0.0, "95 m into the fog: nothing seen")


func test_rain_masks_footsteps() -> void:
	# A sprinting footstep at 22 m: heard in clear weather (30 m), not in rain (18 m).
	var heard: Array[bool] = []
	for w in [Conditions.Weather.CLEAR, Conditions.Weather.RAIN]:
		var p := await _open_world(Conditions.make(12.0, w))
		var n := _watcher()
		n.rotation.y = PI  # looking away
		await physics_frames(2)
		n.hear(p, Vector3(0, 0, 22), 1.0, false)
		heard.append(n.threat(n.clock) != null)
		world.queue_free()
		world = null
		await tree.process_frame
	assert_true(heard[0], "clear: footstep heard")
	assert_false(heard[1], "rain covers the footstep")


func _load_valley(use_seed: int) -> MissionManager:
	MissionManager.request(VALLEY, use_seed)
	scene = load("res://scenes/maps/valley.tscn").instantiate()
	(scene.get_node("Player") as PlayerController).input_enabled = false
	tree.root.add_child(scene)
	await physics_frames(3)
	return scene.get_node("MissionManager") as MissionManager


func _signature(mm: MissionManager) -> String:
	var parts: PackedStringArray = [mm.conditions.describe()]
	for s in tree.get_nodes_in_group("variant_set"):
		parts.append("%s=%s" % [s.name, s.get_child(0).name])
	for e: MissionEventData in mm._event_on:
		parts.append(str(mm._event_on[e]))
	return ",".join(parts)


func test_seed_fixes_conditions_variants_and_events() -> void:
	var sigs: Array[String] = []
	for s in [21, 21, 22, 23, 24, 25]:
		var mm := await _load_valley(s)
		await physics_frames(2)
		var hostiles := 0
		for n in tree.get_nodes_in_group("npc"):
			var a := n as NpcAgent
			if a.identity.faction != Factions.PLAYER_FACTION and not a.is_civilian():
				hostiles += 1
		assert_eq(hostiles, 12, "every variant keeps 12 militia (seed %d)" % s)
		for v in tree.get_nodes_in_group("variant_set"):
			assert_eq(v.get_child_count(), 1, "one option kept in " + v.name)
		var wc := scene.get_node("WorldConditions") as WorldConditions
		assert_eq(wc.conditions.describe(), mm.conditions.describe(), "map shows the mission's conditions")
		sigs.append(_signature(mm))
		MissionManager.clear_requests()
		scene.queue_free()
		scene = null
		await tree.process_frame
	assert_eq(sigs[0], sigs[1], "same seed → same operation")
	var distinct := {}
	for s in sigs:
		distinct[s] = true
	assert_gt(distinct.size(), 3, "seeds vary the operation")


func test_weather_event_and_wandering_patrol() -> void:
	var mm := await _load_valley(3)
	var fog: Variant
	var wander: Variant
	for e in VALLEY.events:
		if e.set_weather >= 0:
			fog = e
		elif e.spawn_group == "wanderers":
			wander = e
	mm._event_on[fog] = true
	mm._event_on[wander] = true
	mm._fire_event(fog)
	mm._fire_event(wander)
	await physics_frames(2)
	assert_eq(mm.conditions.weather, Conditions.Weather.FOG)
	assert_eq((scene.get_node("WorldConditions") as WorldConditions).conditions.weather, Conditions.Weather.FOG)
	assert_eq(mm.spawned.get("wanderers", []).size(), 2, "patrol arrives")
	assert_true(float(mm._event_at[wander]) >= 150.0 and float(mm._event_at[wander]) <= 450.0, "jittered time")
