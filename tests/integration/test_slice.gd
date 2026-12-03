extends TestCase
## The visual overhaul zone (scenes/maps/slice.tscn) stays playable.


func _load_slice() -> Node3D:
	var scene: Node3D = load("res://scenes/maps/slice.tscn").instantiate()
	(scene.get_node("Player") as PlayerController).input_enabled = false
	tree.root.add_child(scene)
	await physics_frames(10)
	return scene


## Opens each house door from the street and walks in.
func test_houses_enterable_through_door() -> void:
	for house_name in ["HouseW2", "HouseE2"]:
		var scene := await _load_slice()
		var player := scene.get_node("Player") as PlayerController
		var house := scene.get_node("Buildings/" + house_name) as Node3D
		var door := house.get_node("WallE/DoorHinge/Door") as Door
		var outward := (door.global_position - house.global_position)
		outward.y = 0.0
		outward = outward.normalized()
		player.global_position = house.global_position + outward * 6.5 + Vector3(0, 0.05, 0)
		player.rotation = Vector3(0, atan2(outward.x, outward.z), 0)  # facing the house (forward = -Z)
		await physics_frames(5)
		door.interact(player.equipment)
		await physics_frames(60)
		player.intent.move = Vector2(0, -1)
		var closest := INF
		var info := ""
		for f in 240:
			await tree.physics_frame
			var p := player.global_position - house.global_position
			closest = minf(closest, Vector2(p.x, p.z).length())
			info = "%s ended at %s" % [house_name, p]
		player.intent.move = Vector2.ZERO
		for i in player.get_slide_collision_count():
			info += " touching " + str((player.get_slide_collision(i).get_collider() as Node).name)
		assert_lt(closest, 1.0, "walked to the middle of the house; " + info)
		scene.queue_free()
		await physics_frames(5)


## Shooting a breakable prop removes it and leaves physical fragments; impacts leave marks.
func test_props_break_and_impacts_leave_marks() -> void:
	var scene := await _load_slice()
	var crates := scene.find_children("*", "StaticBody3D", true, false).filter(func(n: Node) -> bool: return n is Breakable)
	assert_gt(crates.size(), 5, "the zone has breakable props")
	var b := crates[0] as Breakable
	var model := b.get_node(b.model) as Node3D
	var at := b.global_position + Vector3.UP * 0.3
	for i in 6:
		b.on_bullet_hit({"damage": 50.0, "position": at})
		if b.is_broken:
			break
	assert_true(b.is_broken, "broke after enough damage")
	await physics_frames(2)
	assert_false(is_instance_valid(model), "the intact model is gone")
	assert_false(is_instance_valid(b), "its collider is gone")
	var debris := scene.find_child("Debris", true, false)
	assert_true(debris != null and debris.get_child_count() > 0, "fragments were spawned")
	ImpactEffects.spawn(scene, Vector3(12.0, 1.5, 0.0), Vector3.LEFT, "concrete", Vector3.RIGHT)
	ImpactEffects.spawn(scene, Vector3(10.0, 1.2, 0.0), Vector3.LEFT, "flesh", Vector3.RIGHT)
	await physics_frames(2)
	assert_gt(scene.get_node("ImpactMarks").get_child_count(), 0, "bullet hole decal")
	assert_true(scene.has_node("BloodMarks"), "blood decals")
	scene.queue_free()
	await physics_frames(5)
