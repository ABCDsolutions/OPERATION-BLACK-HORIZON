extends SceneTree
## Shared building blocks for the map generators (tools/generate_*.gd):
## greybox materials, environment, boxes, wedges, walls with openings,
## labels, NPC placement and the navmesh bake (ADR-0009, ADR-0012).

const GRID := preload("res://assets/materials/prototype_grid.gdshader")
const NPC := preload("res://scenes/npc/npc.tscn")

var scene_root: Node3D
var mats := {}
## [CollisionShape3D, Mesh] pairs whose faces feed the navmesh bake.
var nav_sources: Array = []
## Extra world-space triangles for the navmesh bake (e.g. Terrain3D geometry).
var nav_faces: Array[PackedVector3Array] = []
## When false, walls with openings only get colliders (a detailed model is the visual).
var visual_walls := true
## Limits the navmesh bake when it has a size (large terrains).
var nav_bounds := AABB()


## Packs [member scene_root] into [param out] and frees it.
func save_scene(out: String) -> Error:
	var packed := PackedScene.new()
	var err := packed.pack(scene_root)
	if err == OK:
		err = ResourceSaver.save(packed, out)
	print("%s -> %s" % [out, error_string(err)])
	scene_root.free()
	return err


## Places an NPC with identity resources/npc/<identity_id>.tres.
func npc(name: String, identity_id: String, pos: Vector3, parent: Node = null, props := {}) -> Node3D:
	var n: Node3D = NPC.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	n.name = name
	n.position = pos + Vector3(0, 0.05, 0)
	(parent if parent else scene_root).add_child(n)
	n.owner = scene_root
	n.set("identity", load("res://resources/npc/%s.tres" % identity_id))
	for k: String in props:
		n.set(k, props[k])
	return n


## Marker3D children of a new group node, named P0, P1...
func markers(name: String, points: Array, parent: Node = null) -> Node3D:
	var g := Node3D.new()
	g.name = name
	_own(g, parent)
	var i := 0
	for p: Vector3 in points:
		var m := Marker3D.new()
		m.name = "P%d" % i
		m.position = p
		_own(m, g)
		i += 1
	return g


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


## PBR material projected in world space so boxes of any size keep the same
## texel density. [param metres] is the size of one tile. Uses the CC0 set in
## assets/textures/cc0/<tex>_albedo/_normal/_roughness.jpg when there is one
## (M11b), else the generated assets/textures/<tex>_albedo/_normal.png (M11).
func _tex_mat(tex: String, metres: float, tint := Color.WHITE, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var cc0 := "res://assets/textures/cc0/%s_%s.jpg"
	var own := "res://assets/textures/%s_%s.png"
	var path := cc0 if ResourceLoader.exists(cc0 % [tex, "albedo"]) else own
	m.albedo_texture = load(path % [tex, "albedo"])
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(path % [tex, "normal"])
	m.roughness = roughness
	if path == cc0:
		# Roughness map in the red channel; [param roughness] scales it.
		m.roughness_texture = load(cc0 % [tex, "roughness"])
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metres
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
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

	var wc := Node.new()
	wc.name = "WorldConditions"
	wc.set_script(load("res://scripts/world/world_conditions.gd"))
	_own(wc)
	wc.set("environment", we)
	wc.set("sun", sun)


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


## Wall centred at [param at] (base at at.y), with one centred opening.
func _wall_with_opening(g: Node3D, name: String, at: Vector3, length: float, height: float, thick: float, open_w: float, open_h: float, sill: float, along_z: bool, with_door := false) -> void:
	var rot := Vector3(0, 90, 0) if along_z else Vector3.ZERO
	var holder := Node3D.new()
	holder.name = name
	holder.position = at
	holder.rotation_degrees = rot
	_own(holder, g)
	if open_w <= 0.0:
		box("Solid", Vector3(length, height, thick), Vector3(0, height * 0.5, 0), "wall", holder, Vector3.ZERO, true, visual_walls)
		return
	var side := (length - open_w) * 0.5
	box("Left", Vector3(side, height, thick), Vector3(-(open_w + side) * 0.5, height * 0.5, 0), "wall", holder, Vector3.ZERO, true, visual_walls)
	box("Right", Vector3(side, height, thick), Vector3((open_w + side) * 0.5, height * 0.5, 0), "wall", holder, Vector3.ZERO, true, visual_walls)
	var top := height - sill - open_h
	if top > 0.01:
		box("Lintel", Vector3(open_w, top, thick), Vector3(0, sill + open_h + top * 0.5, 0), "wall", holder, Vector3.ZERO, true, visual_walls)
	if sill > 0.01:
		box("Sill", Vector3(open_w, sill, thick), Vector3(0, sill * 0.5, 0), "wall", holder, Vector3.ZERO, true, visual_walls)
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


## Interior reverb (M11): sounds made inside [param size] around
## [param pos] also go to the "Interior" bus.
func reverb_area(name: String, size: Vector3, pos: Vector3, parent: Node = null) -> void:
	var a := Area3D.new()
	a.name = name
	a.position = pos
	a.monitoring = false
	a.collision_mask = 0
	a.reverb_bus_enabled = true
	a.reverb_bus_name = &"Interior"
	a.reverb_bus_amount = 0.7
	a.reverb_bus_uniformity = 0.4
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	a.add_child(cs)
	_own(a, parent)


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
	for f in nav_faces:
		src.add_faces(f, Transform3D.IDENTITY)
	if nav_bounds.size != Vector3.ZERO:
		nm.filter_baking_aabb = nav_bounds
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
