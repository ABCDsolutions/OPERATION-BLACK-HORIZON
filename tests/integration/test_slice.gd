extends TestCase
## The visual overhaul zone (scenes/maps/slice.tscn) stays playable.


## [param enemies]: keep the militia (otherwise they are removed so they cannot shoot the test player).
func _load_slice(enemies := false) -> Node3D:
	var scene: Node3D = load("res://scenes/maps/slice.tscn").instantiate()
	(scene.get_node("Player") as PlayerController).input_enabled = false
	if not enemies:
		scene.get_node("People").free()
	tree.root.add_child(scene)
	await physics_frames(10)
	return scene


## The player goes in alone against at least seven hostile militia.
func test_alone_against_the_militia() -> void:
	var scene := await _load_slice(true)
	var agents := scene.find_children("*", "NpcAgent", true, false)
	var hostile := agents.filter(func(n: Node) -> bool: return (n as NpcAgent).identity.faction == Factions.Id.DORRAK)
	assert_gt(hostile.size(), 6, "at least seven enemies")
	assert_eq(agents.size(), hostile.size(), "no squad mates or civilians")
	# The start is out of every enemy's line of sight (behind the wall, standing).
	var player := scene.get_node("Player") as PlayerController
	var eye := player.camera.global_position
	var space := player.get_world_3d().direct_space_state
	for n: NpcAgent in hostile:
		var q := PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 1.6, eye, 1)
		assert_true(not space.intersect_ray(q).is_empty(), "%s cannot see the start" % n.name)
	assert_gt(eye.distance_to((hostile[0] as Node3D).global_position), 40.0, "the start is well away from the militia")
	scene.queue_free()
	await physics_frames(5)


## A loose prop moves when shot, and a prop resting on one that breaks falls instead of floating.
func test_loose_props_move_and_fall() -> void:
	var scene := await _load_slice()
	var props := scene.find_children("*", "RigidBody3D", true, false).filter(func(n: Node) -> bool: return n is Breakable)
	var barrel: Breakable = null
	var crates: Array = []
	for p: Breakable in props:
		if is_inf(p.hit_points) and p.kind == "metal" and barrel == null:
			barrel = p
		elif p.kind == "wood" and not is_inf(p.hit_points):
			crates.append(p)
	assert_true(barrel != null and crates.size() > 1, "loose metal props and wooden ones")
	var start := barrel.global_position
	var shooter := Node3D.new()
	scene.add_child(shooter)
	shooter.global_position = start + Vector3(-5, 1.0, 0)
	barrel.on_bullet_hit({"damage": 60.0, "position": start + Vector3(-0.2, 0.5, 0), "source": shooter})
	await physics_frames(40)
	assert_false(barrel.freeze, "the shot barrel is loose")
	assert_gt(barrel.global_position.distance_to(start), 0.03, "and it moved")
	# Stack one wooden prop on another, then break the one below.
	var below := crates[0] as Breakable
	var above := crates[1] as Breakable
	var top: float = below.global_position.y + (below.get_node("Shape") as CollisionShape3D).shape.get("size").y + 0.02
	above.global_position = Vector3(below.global_position.x, top, below.global_position.z)
	await physics_frames(3)
	var y0 := above.global_position.y
	below.shatter(below.global_position)
	await physics_frames(60)
	assert_false(above.freeze, "the prop on top was loosened")
	assert_lt(above.global_position.y, y0 - 0.1, "and fell")
	scene.queue_free()
	await physics_frames(5)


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
	var crates := scene.find_children("*", "RigidBody3D", true, false).filter(func(n: Node) -> bool: return n is Breakable and not is_inf(n.hit_points))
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
