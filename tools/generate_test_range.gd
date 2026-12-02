extends SceneTree
## Generates res://scenes/maps/test_range.tscn: a greybox movement range.
## Run: godot --headless --path . --script res://tools/generate_test_range.gd
##
## The range is regenerated from code so its measurements stay exact and
## reviewable. Hand edits to the .tscn are overwritten: change this file.

const OUT := "res://scenes/maps/test_range.tscn"
const GRID := preload("res://assets/materials/prototype_grid.gdshader")
const DUMMY := preload("res://scenes/props/target_dummy.tscn")
const NPC := preload("res://scenes/npc/npc.tscn")
const WEAPONS := [
	"res://resources/weapons/ar_k7_kestrel.tres",
	"res://resources/weapons/cx11_lince.tres",
	"res://resources/weapons/dmr30_halcon.tres",
]

var scene_root: Node3D
var mats := {}
## [CollisionShape3D, Mesh] pairs whose faces feed the navmesh bake.
var nav_sources: Array = []


func _initialize() -> void:
	scene_root = Node3D.new()
	scene_root.name = "TestRange"
	_materials()
	_environment()
	_ground()
	_sprint_lane()
	_ramps()
	_stairs()
	_stance_course()
	_cover_lane()
	_building()
	_containers()
	_props_field()
	_armory()
	_shooting_gallery()
	_enemy_post()
	_spawn_and_ui()
	_benchmark_path()
	_mission_anchors()
	_navigation()

	var packed := PackedScene.new()
	var err := packed.pack(scene_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("generate_test_range: %s -> %s" % [OUT, error_string(err)])
	scene_root.free()
	quit(0 if err == OK else 1)


func _own(node: Node, parent: Node = null) -> Node:
	(parent if parent else scene_root).add_child(node)
	node.owner = scene_root
	for c in node.get_children():
		_set_owner_recursive(c)
	return node


func _set_owner_recursive(n: Node) -> void:
	n.owner = scene_root
	for c in n.get_children():
		_set_owner_recursive(c)


func _grid_mat(base: Color, line: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GRID
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("line_color", line)
	return m


func _materials() -> void:
	mats["ground"] = _grid_mat(Color(0.36, 0.37, 0.31), Color(0.25, 0.26, 0.21))
	mats["concrete"] = _grid_mat(Color(0.55, 0.54, 0.5), Color(0.4, 0.4, 0.37))
	mats["wall"] = _grid_mat(Color(0.62, 0.58, 0.5), Color(0.48, 0.45, 0.39))
	mats["accent"] = _grid_mat(Color(0.6, 0.45, 0.2), Color(0.45, 0.33, 0.15))
	var container := StandardMaterial3D.new()
	container.albedo_color = Color(0.29, 0.33, 0.26)
	container.roughness = 0.6
	container.metallic = 0.4
	mats["container"] = container
	mats["wood"] = _grid_mat(Color(0.47, 0.36, 0.24), Color(0.38, 0.29, 0.19))
	var target := StandardMaterial3D.new()
	target.albedo_color = Color(0.75, 0.72, 0.6)
	target.roughness = 0.9
	mats["target"] = target


func _environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.36, 0.45, 0.56)
	sky_mat.sky_horizon_color = Color(0.68, 0.66, 0.62)
	sky_mat.ground_horizon_color = Color(0.5, 0.48, 0.44)
	sky_mat.ground_bottom_color = Color(0.2, 0.19, 0.17)
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.02
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.64, 0.66)
	env.fog_density = 0.0016
	env.fog_aerial_perspective = 0.4
	env.volumetric_fog_density = 0.004
	env.volumetric_fog_albedo = Color(0.85, 0.85, 0.82)
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.9
	env.adjustment_contrast = 1.05

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-38, -135, 0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_blend_splits = true
	_own(sun)

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	we.set_script(load("res://scripts/world/environment_quality.gd"))
	_own(we)
	we.set("sun", sun)


## Static box with mesh + collision. [param pos] is the box centre.
func box(name: String, size: Vector3, pos: Vector3, mat: String, parent: Node = null, rot_deg := Vector3.ZERO, collide := true, visible := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name
	body.position = pos
	body.rotation_degrees = rot_deg
	if visible:
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		var mesh := BoxMesh.new()
		mesh.size = size
		mi.mesh = mesh
		mi.material_override = mats[mat]
		body.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		cs.name = "Collision"
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		var nav_mesh := BoxMesh.new()
		nav_mesh.size = size
		nav_sources.append([cs, nav_mesh])
	_own(body, parent)
	return body


## Right-triangle wedge rising towards -Z (north). [param base_center] is the
## centre of its footprint on the ground. No lip at the low edge, and the high
## edge is exactly [param rise] tall, so it meets platforms seamlessly.
func wedge(name: String, width: float, rise: float, run: float, base_center: Vector3, mat: String, parent: Node = null, visible := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name
	body.position = base_center + Vector3(0, rise * 0.5, 0)
	var mesh := PrismMesh.new()
	mesh.left_to_right = 0.0
	mesh.size = Vector3(run, rise, width)
	if visible:
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		mi.mesh = mesh
		mi.material_override = mats[mat]
		mi.rotation_degrees = Vector3(0, -90, 0)
		body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.name = "Collision"
	cs.shape = mesh.create_convex_shape()
	cs.rotation_degrees = Vector3(0, -90, 0)
	body.add_child(cs)
	nav_sources.append([cs, mesh])
	_own(body, parent)
	return body


func dummy(name: String, pos: Vector3, parent: Node = null) -> Node3D:
	var d: Node3D = DUMMY.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	d.name = name
	d.position = pos
	(parent if parent else scene_root).add_child(d)
	d.owner = scene_root
	return d


## Interactable body on layers 1 (blocks) + 5 (interaction ray).
func interactable(name: String, script_path: String, size: Vector3, pos: Vector3, mat: String, parent: Node = null) -> StaticBody3D:
	var b := box(name, size, pos, mat, parent)
	b.collision_layer = 1 | 16
	b.set_script(load(script_path))
	return b


func group(name: String, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = name
	n.position = pos
	_own(n)
	return n


func label3d(text: String, pos: Vector3, parent: Node = null, size := 64) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = Color(0.95, 0.92, 0.8)
	l.outline_size = 8
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_own(l, parent)


func _ground() -> void:
	box("Ground", Vector3(240, 1, 240), Vector3(0, -0.5, 0), "ground")
	# Perimeter berms so the player cannot walk off the world.
	for i in 4:
		var horizontal := i < 2
		var s := Vector3(240, 4, 2) if horizontal else Vector3(2, 4, 240)
		var p := Vector3(0, 2, 119 * (1 if i == 0 else -1)) if horizontal else Vector3(119 * (1 if i == 2 else -1), 2, 0)
		box("Berm%d" % i, s, p, "concrete")


func _sprint_lane() -> void:
	# 100 m lane heading north (-Z) with a marker every 10 m.
	var g := group("SprintLane", Vector3(-30, 0, 10))
	box("Lane", Vector3(4, 0.02, 100), Vector3(0, 0.01, -50), "concrete", g, Vector3.ZERO, false)
	for m in range(0, 101, 10):
		box("Marker%d" % m, Vector3(0.15, 1.2, 0.15), Vector3(2.4, 0.6, -m), "accent", g)
		label3d("%d m" % m, Vector3(2.4, 1.5, -m), g, 48)
	label3d("PISTA DE CARRERA (100 m)", Vector3(0, 2.6, 2), g)


func _ramps() -> void:
	# Ramps of increasing slope. floor_max_angle is 46°, so 60° is not walkable.
	var g := group("Ramps", Vector3(-10, 0, -20))
	var angles := [15, 30, 45, 60]
	for i in angles.size():
		var a: float = angles[i]
		var length := 6.0  # along the slope
		var rise := length * sin(deg_to_rad(a))
		var run := length * cos(deg_to_rad(a))
		var x := i * 5.0
		wedge("Ramp%d" % a, 3.0, rise, run, Vector3(x, 0, -run * 0.5), "concrete", g)
		box("Top%d" % a, Vector3(3, rise, 3), Vector3(x, rise * 0.5, -run - 1.5), "concrete", g)
		label3d("%d°" % a, Vector3(x, 1.2, 1.5), g)
	label3d("RAMPAS", Vector3(7.5, 3.5, 2.5), g)


func _stairs() -> void:
	# 12 steps of 0.18 m x 0.28 m. Collision is a smooth invisible ramp so the
	# capsule does not snag; steps are visual only.
	var g := group("Stairs", Vector3(18, 0, -20))
	var steps := 12
	var rise := 0.18
	var tread := 0.28
	for i in steps:
		box("Step%d" % i, Vector3(2.4, rise * (i + 1), tread), Vector3(0, rise * (i + 1) * 0.5, -tread * i - tread * 0.5), "concrete", g, Vector3.ZERO, false)
	var total_rise := rise * steps
	var total_run := tread * steps
	wedge("StairRamp", 2.4, total_rise, total_run, Vector3(0, 0, -total_run * 0.5), "concrete", g, false)
	box("Landing", Vector3(2.4, total_rise, 3), Vector3(0, total_rise * 0.5, -total_run - 1.5), "concrete", g)
	label3d("ESCALERA", Vector3(0, 1.5, 1.5), g)


func _stance_course() -> void:
	# Crouch tunnel (1.4 m clearance) then prone crawl (0.75 m clearance).
	var g := group("StanceCourse", Vector3(30, 0, 10))
	_tunnel(g, "Crouch", Vector3(0, 0, 0), 6.0, 1.4)
	_tunnel(g, "Prone", Vector3(0, 0, -9), 6.0, 0.75)
	label3d("AGACHARSE (1,4 m)", Vector3(0, 2.6, 0), g)
	label3d("CUERPO A TIERRA (0,75 m)", Vector3(0, 2.0, -9), g)


func _tunnel(g: Node3D, name: String, at: Vector3, length: float, clearance: float) -> void:
	var w := 1.6
	box(name + "Roof", Vector3(w + 0.6, 0.3, length), at + Vector3(0, clearance + 0.15, -length * 0.5 - 3), "wall", g)
	box(name + "WallL", Vector3(0.3, clearance, length), at + Vector3(-w * 0.5 - 0.15, clearance * 0.5, -length * 0.5 - 3), "wall", g)
	box(name + "WallR", Vector3(0.3, clearance, length), at + Vector3(w * 0.5 + 0.15, clearance * 0.5, -length * 0.5 - 3), "wall", g)


func _cover_lane() -> void:
	# Low (1.0 m) and high (2.2 m) cover with corners for leaning, facing
	# target silhouettes downrange.
	var g := group("CoverLane", Vector3(0, 0, 30))
	for i in 4:
		box("LowCover%d" % i, Vector3(2.4, 1.0, 0.4), Vector3(-9 + i * 6, 0.5, 0), "concrete", g)
	for i in 3:
		box("HighCover%d" % i, Vector3(0.4, 2.2, 2.4), Vector3(-6 + i * 6, 1.1, -5), "wall", g)
	for i in 6:
		dummy("Dummy%d" % i, Vector3(-12.5 + i * 5, 0, -30 - (i % 3) * 8), g)
	label3d("COBERTURAS E INCLINACIÓN (Q / E)", Vector3(0, 2.8, 2), g)


func _building() -> void:
	# Two-storey shell: 12 x 8 m, 0.25 m walls, 2.1 x 1.0 m doors, windows at
	# 1.0 m sill height, internal stair to the upper floor.
	var g := group("Building", Vector3(-60, 0, -55))
	var t := 0.25
	var h := 3.0
	var w := 12.0
	var d := 8.0
	box("Floor", Vector3(w, 0.1, d), Vector3(0, 0.05, 0), "concrete", g)
	# South wall with door in the middle
	_wall_with_opening(g, "South", Vector3(0, 0, d * 0.5), w, h, t, 1.0, 2.1, 0.0, false, true)
	_wall_with_opening(g, "North", Vector3(0, 0, -d * 0.5), w, h, t, 1.6, 1.2, 1.0, false)
	_wall_with_opening(g, "East", Vector3(w * 0.5, 0, 0), d, h, t, 1.0, 2.1, 0.0, true, true)
	_wall_with_opening(g, "West", Vector3(-w * 0.5, 0, 0), d, h, t, 1.6, 1.2, 1.0, true)
	# Upper floor slab with stair opening on the west side
	box("UpperFloorA", Vector3(w - 3.2, 0.2, d), Vector3(1.6, h + 0.1, 0), "concrete", g)
	# Slab north of the stairwell; the stairs arrive at its southern edge (z=-1).
	box("UpperFloorB", Vector3(3.2, 0.2, 3.0), Vector3(-w * 0.5 + 1.6, h + 0.1, -2.5), "concrete", g)
	# Interior stair along the west wall, rising to the north from z=3 to z=-1
	var top := h + 0.2
	var steps := 16
	var rise := top / steps
	var tread := 0.25
	var z0 := d * 0.5 - 1.0
	for i in steps:
		box("Step%d" % i, Vector3(1.2, rise * (i + 1), tread), Vector3(-w * 0.5 + 0.9, rise * (i + 1) * 0.5, z0 - tread * i - tread * 0.5), "concrete", g, Vector3.ZERO, false)
	var run := tread * steps
	wedge("StairRamp", 1.2, top, run, Vector3(-w * 0.5 + 0.9, 0, z0 - run * 0.5), "concrete", g, false)
	# Parapet on the roof level
	box("Roof", Vector3(w, 0.2, d), Vector3(0, h * 2 + 0.1, 0), "concrete", g)
	_wall_with_opening(g, "UpperS", Vector3(0, h + 0.2, d * 0.5), w, h - 0.2, t, 1.6, 1.2, 1.0, false)
	_wall_with_opening(g, "UpperN", Vector3(0, h + 0.2, -d * 0.5), w, h - 0.2, t, 1.6, 1.2, 1.0, false)
	_wall_with_opening(g, "UpperE", Vector3(w * 0.5, h + 0.2, 0), d, h - 0.2, t, 1.6, 1.2, 1.0, true)
	_wall_with_opening(g, "UpperW", Vector3(-w * 0.5, h + 0.2, 0), d, h - 0.2, t, 0.0, 0.0, 0.0, true)
	label3d("EDIFICIO (puertas 1,0 × 2,1 m)", Vector3(0, 6.8, d * 0.5 + 1), g)


## Wall centred at [param at] (base at at.y), with one centred opening.
func _wall_with_opening(g: Node3D, name: String, at: Vector3, length: float, height: float, thick: float, open_w: float, open_h: float, sill: float, along_z: bool, with_door := false) -> void:
	var rot := Vector3(0, 90, 0) if along_z else Vector3.ZERO
	var holder := Node3D.new()
	holder.name = name
	holder.position = at
	holder.rotation_degrees = rot
	_own(holder, g)
	if open_w <= 0.0:
		box("Solid", Vector3(length, height, thick), Vector3(0, height * 0.5, 0), "wall", holder)
		return
	var side := (length - open_w) * 0.5
	box("Left", Vector3(side, height, thick), Vector3(-(open_w + side) * 0.5, height * 0.5, 0), "wall", holder)
	box("Right", Vector3(side, height, thick), Vector3((open_w + side) * 0.5, height * 0.5, 0), "wall", holder)
	var top := height - sill - open_h
	if top > 0.01:
		box("Lintel", Vector3(open_w, top, thick), Vector3(0, sill + open_h + top * 0.5, 0), "wall", holder)
	if sill > 0.01:
		box("Sill", Vector3(open_w, sill, thick), Vector3(0, sill * 0.5, 0), "wall", holder)
	if with_door:
		var hinge := Node3D.new()
		hinge.name = "DoorHinge"
		hinge.position = Vector3(-open_w * 0.5 + 0.02, 0, 0)
		_own(hinge, holder)
		var door := AnimatableBody3D.new()
		door.name = "Door"
		door.collision_layer = 1 | 16
		door.position = Vector3(open_w * 0.5 - 0.02, (open_h - 0.03) * 0.5 + 0.01, 0)
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(open_w - 0.06, open_h - 0.03, 0.05)
		mi.mesh = mesh
		mi.material_override = mats["wood"]
		door.add_child(mi)
		var cs := CollisionShape3D.new()
		cs.name = "Collision"
		var shape := BoxShape3D.new()
		shape.size = mesh.size
		cs.shape = shape
		door.add_child(cs)
		door.set_script(load("res://scripts/world/door.gd"))
		_own(door, hinge)


func _containers() -> void:
	var g := group("Containers", Vector3(35, 0, -45))
	var spots := [Vector3(0, 0, 0), Vector3(0, 0, 3.2), Vector3(7, 0, -4), Vector3(0, 2.6, 1.6), Vector3(-8, 0, 6)]
	var rots := [0, 0, 70, 0, 20]
	for i in spots.size():
		box("Container%d" % i, Vector3(6.06, 2.59, 2.44), spots[i] + Vector3(0, 1.295, 0), "container", g, Vector3(0, rots[i], 0))
	label3d("CONTENEDORES (6,1 × 2,6 m)", Vector3(0, 6.5, 3), g)


func _props_field() -> void:
	# Deterministic scatter of crates and pillars to give the benchmark some
	# draw calls and shadows. Seeded so the layout never changes.
	var g := group("PropField", Vector3(70, 0, 70))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1701
	for i in 160:
		var s := rng.randf_range(0.6, 1.6)
		var tall := rng.randf() < 0.25
		var size := Vector3(s, s * (3.0 if tall else 1.0), s)
		var p := Vector3(rng.randf_range(-35, 35), size.y * 0.5, rng.randf_range(-25, 25))
		box("Prop%d" % i, size, p, "wall" if tall else "accent", g, Vector3(0, rng.randf_range(0, 90), 0))
	label3d("CAMPO DE OBJETOS", Vector3(0, 4, 28), g)


func _armory() -> void:
	# Next to the spawn: one rack per weapon and an ammo crate.
	var g := group("Armory", Vector3(0, 0, 46))
	for i in WEAPONS.size():
		var rack := interactable("Rack%d" % i, "res://scripts/world/weapon_rack.gd", Vector3(0.9, 1.1, 0.25), Vector3(3.0 + i * 1.3, 0.55, 0), "wood", g)
		rack.set("weapon", load(WEAPONS[i]))
		var wd: WeaponData = load(WEAPONS[i])
		label3d(wd.display_name, Vector3(3.0 + i * 1.3, 1.45, 0.2), g, 32)
	interactable("AmmoCrate", "res://scripts/world/ammo_crate.gd", Vector3(0.9, 0.5, 0.55), Vector3(-3.0, 0.25, 0), "container", g)
	label3d("MUNICIÓN", Vector3(-3.0, 1.0, 0.3), g, 32)
	label3d("ARMERÍA  [F] interactuar", Vector3(1.5, 2.3, 0.5), g, 40)


func _shooting_gallery() -> void:
	# Firing line at z=100 facing north; dummies at 25-200 m.
	var g := group("Gallery", Vector3(-90, 0, 100))
	box("FiringLine", Vector3(14, 0.02, 0.3), Vector3(0, 0.01, 0), "accent", g, Vector3.ZERO, false)
	box("Bench", Vector3(3, 0.9, 0.7), Vector3(-4, 0.45, -0.8), "wood", g)
	interactable("AmmoCrate", "res://scripts/world/ammo_crate.gd", Vector3(0.9, 0.5, 0.55), Vector3(4, 0.25, 0.8), "container", g)
	for i in WEAPONS.size():
		var rack := interactable("Rack%d" % i, "res://scripts/world/weapon_rack.gd", Vector3(0.9, 1.1, 0.25), Vector3(6 + i * 1.3, 0.55, 1.5), "wood", g)
		rack.set("weapon", load(WEAPONS[i]))
	for dist in [25, 50, 100, 150, 200]:
		for k in 2:
			dummy("Dummy%d_%d" % [dist, k], Vector3(-3 + k * 6, 0, -dist), g)
		box("Berm%d" % dist, Vector3(10, 0.6, 0.6), Vector3(0, 0.3, -dist + 1.5), "concrete", g)
		label3d("%d m" % dist, Vector3(0, 2.4, -dist), g, 96)
	# Penetration demo at 15 m: wood plank wall vs concrete wall, dummy behind each.
	var wood := box("WoodWall", Vector3(2.0, 2.0, 0.05), Vector3(-6, 1.0, -15), "wood", g)
	wood.set_meta("material", "wood")
	dummy("DummyBehindWood", Vector3(-6, 0, -16.5), g)
	box("ConcreteWall", Vector3(2.0, 2.0, 0.25), Vector3(6, 1.0, -15), "concrete", g)
	dummy("DummyBehindConcrete", Vector3(6, 0, -16.5), g)
	label3d("MADERA 5 cm", Vector3(-6, 2.4, -15), g, 40)
	label3d("HORMIGÓN 25 cm", Vector3(6, 2.4, -15), g, 40)
	label3d("GALERÍA DE TIRO", Vector3(0, 3.2, 1), g)


func _enemy_post() -> void:
	# Dorrak militia guarding the container yard inside a walled compound
	# (2.4 m blast walls hide the yard from the rest of the range; gaps to
	# the south, west and north are the ways in). Stealth scenario for M4.
	var g := group("EnemyPost", Vector3(35, 0, -45))
	var half := 17.0
	var wall_h := 2.4
	var gap := 4.0
	# South wall, gap at x = +8
	_compound_wall(g, "WallS", Vector3(-half, 0, half), Vector3(8 - gap * 0.5, 0, half), wall_h)
	_compound_wall(g, "WallS2", Vector3(8 + gap * 0.5, 0, half), Vector3(half, 0, half), wall_h)
	# West wall, gap at z = 0
	_compound_wall(g, "WallW", Vector3(-half, 0, -half), Vector3(-half, 0, -gap * 0.5), wall_h)
	_compound_wall(g, "WallW2", Vector3(-half, 0, gap * 0.5), Vector3(-half, 0, half), wall_h)
	# North wall, gap at x = -6
	_compound_wall(g, "WallN", Vector3(-half, 0, -half), Vector3(-6 - gap * 0.5, 0, -half), wall_h)
	_compound_wall(g, "WallN2", Vector3(-6 + gap * 0.5, 0, -half), Vector3(half, 0, -half), wall_h)
	# East wall, solid
	_compound_wall(g, "WallE", Vector3(half, 0, -half), Vector3(half, 0, half), wall_h)
	# Low sandbag cover outside the south gap and inside the yard
	box("SandbagsS", Vector3(3.0, 1.0, 0.8), Vector3(2, 0.5, half + 6), "wall", g)
	box("SandbagsW", Vector3(0.8, 1.0, 3.0), Vector3(-half - 7, 0.5, -5), "wall", g)
	box("SandbagsIn", Vector3(3.0, 1.0, 0.8), Vector3(6, 0.5, 6), "wall", g)
	var routes := {
		"RouteA": [Vector3(-12, 0, -8), Vector3(12, 0, -8), Vector3(12, 0, 10), Vector3(-12, 0, 10)],
		"RouteB": [Vector3(-14, 0, 2), Vector3(-14, 0, 14), Vector3(4, 0, 14)],
	}
	for rname: String in routes:
		var r := Node3D.new()
		r.name = rname
		_own(r, g)
		var i := 0
		for p: Vector3 in routes[rname]:
			var m := Marker3D.new()
			m.name = "WP%d" % i
			m.position = p
			_own(m, r)
			i += 1
	var squad := [
		["Veteran", "dorrak_militia_veteran", Vector3(-12, 0, -8), "RouteA"],
		["Rifleman", "dorrak_militia_rifleman", Vector3(-14, 0, 2), "RouteB"],
		["Recruit", "dorrak_militia_recruit", Vector3(9, 0, 4), ""],
		["Marksman", "dorrak_militia_marksman", Vector3(-4, 0, -6), ""],
	]
	for s: Array in squad:
		var npc: Node3D = NPC.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		npc.name = s[0]
		npc.position = s[2] + Vector3(0, 0.05, 0)
		g.add_child(npc)
		npc.owner = scene_root
		npc.set("identity", load("res://resources/npc/%s.tres" % s[1]))
		if s[3] != "":
			npc.set("patrol_route", g.get_node(s[3]))
	label3d("PUESTO ENEMIGO (F4: depurar IA)", Vector3(0, 7.5, 0), g, 48)


## Named points missions refer to (ADR-0008). The range works without a
## mission; MissionManager stays idle unless one was requested.
func _mission_anchors() -> void:
	var g := group("Anchors")
	var points := {
		"Overwatch": Vector3(18, 2.16, -24.9),
		"IntelCase": Vector3(45, 0.8, -55),
		"Extraction": Vector3(-45, 0, 45),
		"ReinforcementRally": Vector3(35, 0, -50),
	}
	for n: String in points:
		var m := Marker3D.new()
		m.name = n
		m.position = points[n]
		_own(m, g)
	var rs := Marker3D.new()
	rs.name = "ReinforcementSpawn"
	rs.position = Vector3(35, 0, -95)
	_own(rs, g)
	for i in 4:
		var p := Marker3D.new()
		p.name = "P%d" % i
		p.position = Vector3(-6 + i * 4, 0, (i % 2) * 3)
		_own(p, rs)
	box("IntelTable", Vector3(1.4, 0.8, 0.8), Vector3(45, 0.4, -55), "wood")
	box("LzPole", Vector3(0.15, 3.0, 0.15), Vector3(-45, 1.5, 45), "accent")
	label3d("ZONA DE EXTRACCIÓN", Vector3(-45, 3.6, 45))
	for n: String in ["MissionManager", "MissionScreens"]:
		var node := (CanvasLayer.new() if n == "MissionScreens" else Node.new()) as Node
		node.name = n
		node.set_script(load("res://scripts/mission/mission_manager.gd" if n == "MissionManager" else "res://scripts/ui/mission_screens.gd"))
		_own(node)


## Straight wall from [param a] to [param b] (both on the ground, axis-aligned).
func _compound_wall(g: Node3D, name: String, a: Vector3, b: Vector3, h: float) -> void:
	var t := 0.6
	var mid := (a + b) * 0.5
	var size := Vector3(absf(b.x - a.x) + t, h, t) if absf(b.x - a.x) > absf(b.z - a.z) else Vector3(t, h, absf(b.z - a.z) + t)
	box(name, size, mid + Vector3(0, h * 0.5, 0), "concrete", g)


## Bakes the NPC navmesh from the static colliders recorded while building.
## Done here (not at runtime) so the map loads instantly and diffs show
## when walkable space changes.
func _navigation() -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.25
	nm.agent_max_slope = 46.0
	nm.region_min_size = 4.0
	var src := NavigationMeshSourceGeometryData3D.new()
	for e: Array in nav_sources:
		var cs: CollisionShape3D = e[0]
		var mesh: Mesh = e[1]
		src.add_faces(mesh.get_faces(), _xform_in_scene(cs))
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	var region := NavigationRegion3D.new()
	region.name = "Navigation"
	region.navigation_mesh = nm
	_own(region)
	print("navmesh: %d vertices, %d polygons" % [nm.get_vertices().size(), nm.get_polygon_count()])


func _xform_in_scene(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p and p != scene_root:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _spawn_and_ui() -> void:
	var spawn := Marker3D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = Vector3(0, 0.05, 50)
	_own(spawn)
	var player: Node3D = load("res://scenes/player/player.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = spawn.position
	scene_root.add_child(player)
	player.owner = scene_root
	# Fire team Horizon: follows the player (squad orders with V).
	var team := [["Ivek", "horizon_ivek", Vector3(-3, 0.05, 53)], ["Ferreira", "horizon_ferreira", Vector3(3, 0.05, 53)],
		["Okafor", "horizon_okafor", Vector3(0, 0.05, 56)]]
	for t: Array in team:
		var npc: Node3D = NPC.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		npc.name = t[0]
		npc.position = t[2]
		scene_root.add_child(npc)
		npc.owner = scene_root
		npc.set("identity", load("res://resources/npc/%s.tres" % t[1]))
		npc.set("squad_member", true)
	for p in ["res://scenes/ui/hud.tscn", "res://scenes/ui/pause_menu.tscn"]:
		var n: Node = load(p).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		scene_root.add_child(n)
		n.owner = scene_root


func _benchmark_path() -> void:
	var g := group("BenchmarkPath")
	var pts := [
		Vector3(0, 1.7, 50), Vector3(0, 1.7, 20), Vector3(-20, 1.7, 0), Vector3(-30, 1.7, -40), Vector3(-60, 1.7, -45),
		Vector3(-60, 1.7, -55), Vector3(-45, 1.7, -55), Vector3(-10, 4.0, -60), Vector3(30, 3.0, -50), Vector3(45, 2.0, -10),
		Vector3(45, 1.7, 40), Vector3(65, 2.5, 60), Vector3(80, 1.7, 85), Vector3(30, 1.7, 95), Vector3(0, 1.7, 50),
	]
	for i in pts.size():
		var m := Marker3D.new()
		m.name = "P%02d" % i
		m.position = pts[i]
		_own(m, g)
	var auto := Node.new()
	auto.name = "DevAutomation"
	auto.set_script(load("res://scripts/core/dev_automation.gd"))
	_own(auto)
	auto.set("path_root", g)
