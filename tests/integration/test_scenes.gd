extends TestCase
## Every scene loads and instantiates; the test range behaves as designed.


func test_all_scenes_instantiate() -> void:
	var paths := _find("res://scenes", ".tscn")
	assert_gt(paths.size(), 4, "scenes found")
	for p in paths:
		var ps := load(p) as PackedScene
		assert_true(ps != null, "load " + p)
		if ps:
			var inst := ps.instantiate()
			assert_true(inst != null, "instantiate " + p)
			if inst:
				inst.free()


func _find(dir: String, ext: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_find(dir.path_join(d), ext))
	return out


func _load_range() -> Node3D:
	var scene: Node3D = load("res://scenes/maps/test_range.tscn").instantiate()
	(scene.get_node("Player") as PlayerController).input_enabled = false
	tree.root.add_child(scene)
	await physics_frames(5)
	return scene


func test_enemy_post_quiet_at_spawn() -> void:
	# The compound walls hide the player at spawn: the post keeps patrolling
	# (and its NPCs path with the navmesh) instead of opening fire.
	var scene := await _load_range()
	var npcs := tree.get_nodes_in_group("npc")
	await physics_frames(60 * 12)
	for n in npcs:
		var agent := n as NpcAgent
		assert_true(agent.uses_navigation(), agent.name + " uses the navmesh")
		assert_true(agent.threat(agent.clock) == null, agent.name + " has not detected the player at spawn")
	assert_eq(tree.get_first_node_in_group("player").get("alive"), true)
	scene.queue_free()
	await tree.process_frame


func test_range_layout() -> void:
	var scene := await _load_range()
	assert_true(scene.has_node("PlayerSpawn"))
	assert_true(scene.has_node("Hud"))
	assert_true(scene.has_node("PauseMenu"))
	assert_true(scene.has_node("WorldEnvironment"))
	assert_gt(scene.get_node("BenchmarkPath").get_child_count(), 2)
	assert_eq(tree.get_nodes_in_group("target").size(), 18, "6 cover-lane + 10 gallery + 2 penetration dummies")
	assert_eq(tree.get_nodes_in_group("player").size(), 1)
	var npcs := tree.get_nodes_in_group("npc")
	assert_eq(npcs.size(), 7, "enemy post: 4 NPCs + 3 squad members")
	var patrolling := 0
	var hostile := 0
	for n in npcs:
		var agent := n as NpcAgent
		assert_true(agent.identity != null, "NPC has an identity")
		if Factions.is_hostile(agent.identity.faction, Factions.PLAYER_FACTION):
			hostile += 1
		if agent.patrol_route != null:
			patrolling += 1
	assert_eq(patrolling, 2, "two NPCs patrol")
	assert_eq(hostile, 4, "4 hostiles at the post")
	var squad := scene.get_node("Player/Squad") as Squad
	assert_eq(squad.members.size(), 3, "the squad adopted Ivek, Ferreira and Okafor")
	var nav := scene.get_node("Navigation") as NavigationRegion3D
	assert_gt(nav.navigation_mesh.get_polygon_count(), 100, "baked navmesh")
	var player := scene.get_node("Player") as PlayerController
	await physics_frames(30)
	assert_true(player.is_on_floor(), "player lands on range ground")
	scene.queue_free()
	await tree.process_frame


## Highest point reached while walking for [param frames]. The platforms are
## short, so the player walks off the far end afterwards.
func _max_height_while_walking(player: PlayerController, frames: int) -> float:
	var top := player.global_position.y
	for i in frames:
		await tree.physics_frame
		top = maxf(top, player.global_position.y)
	return top


## Walks up each ramp for 5 s; 15–45° must be climbable, 60° must not.
func test_ramp_walkability() -> void:
	var results := {}
	for angle in [15, 30, 45, 60]:
		var scene := await _load_range()
		var player := scene.get_node("Player") as PlayerController
		var ramp := scene.get_node("Ramps/Ramp%d" % angle) as Node3D
		player.global_position = Vector3(ramp.global_position.x, 0.05, -18.0)
		player.rotation = Vector3.ZERO
		await physics_frames(5)
		player.intent.move = Vector2(0, -1)
		results[angle] = await _max_height_while_walking(player, 300)
		scene.queue_free()
		await tree.process_frame
	var tops := {15: 6.0 * sin(deg_to_rad(15)), 30: 6.0 * sin(deg_to_rad(30)), 45: 6.0 * sin(deg_to_rad(45))}
	for a in tops:
		assert_gt(results[a], tops[a] - 0.3, "reached top of %d° ramp" % a)
	assert_lt(results[60], 1.0, "60° ramp is not walkable")


func test_stairs_climbable() -> void:
	var scene := await _load_range()
	var player := scene.get_node("Player") as PlayerController
	var stairs := scene.get_node("Stairs") as Node3D
	player.global_position = stairs.global_position + Vector3(0, 0.05, 1.0)
	player.rotation = Vector3.ZERO
	await physics_frames(5)
	player.intent.move = Vector2(0, -1)
	var top := await _max_height_while_walking(player, 240)
	assert_gt(top, 2.0, "climbed outdoor stairs")
	scene.queue_free()
	await tree.process_frame


func test_building_upper_floor_reachable() -> void:
	var scene := await _load_range()
	var player := scene.get_node("Player") as PlayerController
	var b := scene.get_node("Building") as Node3D
	# Inside, at the foot of the interior stair (west side), facing north.
	player.global_position = b.global_position + Vector3(-5.1, 0.15, 3.5)
	player.rotation = Vector3.ZERO
	await physics_frames(5)
	player.intent.move = Vector2(0, -1)
	var top := await _max_height_while_walking(player, 300)
	assert_gt(top, 3.0, "reached upper floor")
	scene.queue_free()
	await tree.process_frame


func test_main_menu_builds() -> void:
	var menu: Control = load("res://scenes/ui/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	assert_gt(menu.get_child_count(), 1, "menu built its UI")
	menu.queue_free()
	await tree.process_frame
