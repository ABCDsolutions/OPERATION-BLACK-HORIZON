extends "res://tools/map_builder.gd"
## Generates res://scenes/maps/slice.tscn: the visual vertical slice (docs/VISUAL_AUDIT.md).
## The 60 × 60 m centre of Valle Seco (the street between HouseW2 and HouseE2, the well and
## the square walls) at final visual quality, inside a 128 m playable box of real terrain.
## Same coordinates as tools/generate_valley.gd so it can grow into the full map.
## Run: godot --headless --path . --script res://tools/generate_slice.gd
## (needs `godot --headless --path . --import` first, and the Terrain3D addon).
##
## Visuals are models (assets/models, Poly Haven CC0 + tools/art/build_houses.py); every
## collider is an invisible box or the Terrain3D heightfield, and the navmesh is baked from both.

const OUT := "res://scenes/maps/slice.tscn"
const TERRAIN_DIR := "res://assets/terrain/slice"
const SKY := "res://assets/sky/kloofendal_43d_clear_puresky_2k.exr"
const M := "res://assets/models/"
## Terrain: 2 × 2 regions of 256 vertices at 0.5 m = 256 × 256 m; outside, Terrain3D's noise background.
const T_HALF := 128.0
const SPACING := 0.5
## Invisible walls keep the player inside this half-size (m).
const PLAY_HALF := 64.0
const TEXTURES := ["sparse_grass", "withered_grass", "brown_mud_dry", "rocky_trail", "dry_ground_rocks", "rock_face"]
enum Tex { GRASS, WITHERED, MUD, TRAIL, GROUND, ROCK }

var rng := RandomNumberGenerator.new()
var hills := FastNoiseLite.new()
var bumps := FastNoiseLite.new()
var patches := FastNoiseLite.new()
var terrain: Terrain3D
## Rectangles kept flat and free of scatter: [centre: Vector2, half: Vector2, margin: float]
var _pads: Array = []
var _blockers: Array = []  # [Vector2 centre, radius] occupied by props/trees


func _initialize() -> void:
	rng.seed = 6060
	hills.seed = 11
	hills.frequency = 0.012
	hills.fractal_octaves = 4
	bumps.seed = 23
	bumps.frequency = 0.08
	bumps.fractal_octaves = 3
	patches.seed = 5
	patches.frequency = 0.035
	patches.fractal_octaves = 3
	scene_root = Node3D.new()
	scene_root.name = "VisualSlice"
	root.add_child(scene_root)  # Terrain3D builds its data only inside the tree
	_slice_materials()
	_sky_and_light()
	_pads = [
		[Vector2(-16, 0), Vector2(4.6, 3.6), 3.0], [Vector2(16, 0), Vector2(6.4, 3.6), 3.0],  # houses (+ awning)
		[Vector2(-6, 10), Vector2(1.2, 1.2), 1.5], [Vector2(7, -12), Vector2(3.2, 0.4), 1.0],  # well, square walls
		[Vector2(-7, -6), Vector2(0.4, 2.7), 1.0], [Vector2(-20.5, 6.6), Vector2(4.6, 0.4), 1.0],  # yard wall
	]
	await _terrain()
	_houses()
	_square()
	_props_outside()
	_props_inside()
	_trees_and_rocks()
	_ground_cover()
	_people()
	_player()
	_bounds()
	_benchmark()
	nav_bounds = AABB(Vector3(-PLAY_HALF - 2, -20, -PLAY_HALF - 2), Vector3(PLAY_HALF * 2 + 4, 60, PLAY_HALF * 2 + 4))
	nav_faces.append(terrain.generate_nav_mesh_source_geometry(nav_bounds, false))
	_navigation()
	terrain.data.save_directory(TERRAIN_DIR)
	root.remove_child(scene_root)
	var err := save_scene(OUT)
	quit(0 if err == OK else 1)


# --- Materials, sky and light ------------------------------------------------------

func _pbr(tex: String, dir := "res://assets/models/buildings/textures/") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(dir + tex + "_diff_2k.jpg")
	m.normal_enabled = true
	m.normal_texture = load(dir + tex + "_nor_gl_2k.jpg")
	m.roughness_texture = load(dir + tex + "_arm_2k.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	return m


func _slice_materials() -> void:
	# Doors are the only moving pieces still built here: a slab with the door photo stretched on it.
	var door := _pbr("rough_pine_door")
	door.uv1_triplanar = true
	door.uv1_scale = Vector3(1.0 / 1.14, -1.0 / 2.07, 1.0 / 1.14)
	door.uv1_offset = Vector3(0.5, 0.5, 0.5)
	mats["wood"] = door


func _sky_and_light() -> void:
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = load(SKY)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# The HDRI's sun sits at azimuth 36°; turn the sky so it matches the light (azimuth 200°).
	env.sky_rotation = Vector3(0, deg_to_rad(-164.0), 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 1.2
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.78, 0.86)
	env.fog_density = 0.0006
	env.fog_sky_affect = 0.15
	env.fog_aerial_perspective = 0.6
	env.volumetric_fog_density = 0.002
	env.volumetric_fog_albedo = Color(0.9, 0.92, 0.95)
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	env.adjustment_contrast = 1.03

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, -20, 0)  # azimuth 200° (SSW); WorldConditions sets the pitch by the hour
	sun.light_color = Color(1.0, 0.97, 0.93)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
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


# --- Terrain -------------------------------------------------------------------------

## Distance (m) from point [param p] to the rectangle centred at [param c] with half size [param h].
static func _rect_dist(p: Vector2, c: Vector2, h: Vector2) -> float:
	var d := (p - c).abs() - h
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length()


## X of the road centre line: straight through the village, winding beyond it.
static func road_x(z: float) -> float:
	return 4.0 * sin(z / 33.0) * smoothstep(40.0, 70.0, absf(z))


func _road_dist(x: float, z: float) -> float:
	return absf(x - road_x(z)) + bumps.get_noise_2d(x * 3.0, z * 3.0) * 0.35


func _height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var from_road := absf(x - road_x(z))
	var core := _rect_dist(p, Vector2.ZERO, Vector2(26, 34))
	# Valley: hills rise away from the road and the village, higher to the west.
	var rise := smoothstep(0.0, 70.0, core) * smoothstep(6.0, 40.0, from_road)
	var hill := (9.0 + 9.0 * hills.get_noise_2d(x, z)) * rise * rise * (1.0 + 0.35 * clampf(-x / 90.0, -0.6, 1.0))
	var ground := bumps.get_noise_2d(x, z) * lerpf(0.18, 0.5, smoothstep(0.0, 25.0, core)) + hill
	# Road: slightly sunken, with ditches outside the village centre.
	var rd := _road_dist(x, z)
	var road_mask := 1.0 - smoothstep(3.0, 4.0, rd)
	ground = lerpf(ground, bumps.get_noise_2d(x * 0.5, z * 0.5) * 0.08 - 0.06, road_mask)
	var ditch := exp(-pow((rd - 5.0) / 0.7, 2.0)) * 0.45 * smoothstep(16.0, 24.0, absf(z))
	ground -= ditch
	# Flat pads under buildings, walls and the well.
	for pad: Array in _pads:
		var d := _rect_dist(p, pad[0], pad[1])
		ground = lerpf(0.0, ground, smoothstep(0.0, pad[2], d))
	return ground


func _texture_at(x: float, z: float, h: float, slope: float) -> Array:
	## [base, overlay, blend 0..255]
	var p := Vector2(x, z)
	var rd := _road_dist(x, z)
	var n := patches.get_noise_2d(x, z) * 0.5 + 0.5
	var trampled := 1.0 - smoothstep(2.0, 9.0, _rect_dist(p, Vector2.ZERO, Vector2(12, 9)))
	var base := Tex.GRASS
	var over := Tex.WITHERED
	var blend := smoothstep(0.55, 0.85, n) * 0.8
	if rd < 4.2:
		base = Tex.TRAIL
		over = Tex.MUD
		blend = clampf(smoothstep(1.5, 4.0, rd) + n * 0.3, 0.0, 1.0)
	elif rd < 6.2 and absf(z) > 16.0:  # ditch
		base = Tex.MUD
		over = Tex.GRASS
		blend = smoothstep(5.2, 6.2, rd)
	elif slope > 0.5:
		base = Tex.GROUND
		over = Tex.ROCK
		blend = smoothstep(0.5, 0.9, slope)
	elif trampled > 0.25:
		base = Tex.MUD
		over = Tex.GRASS
		blend = clampf(1.0 - trampled + n * 0.5, 0.0, 1.0)
	elif h > 8.0 and n < 0.35:
		base = Tex.GRASS
		over = Tex.GROUND
		blend = 0.45
	return [base, over, int(blend * 255.0)]


func _terrain() -> void:
	var dir := DirAccess.open(TERRAIN_DIR)
	if dir == null:
		DirAccess.make_dir_recursive_absolute(TERRAIN_DIR)
	else:
		for f in dir.get_files():
			dir.remove(f)
	terrain = Terrain3D.new()
	terrain.name = "Terrain3D"
	terrain.change_region_size(256)
	terrain.vertex_spacing = SPACING
	var assets := Terrain3DAssets.new()
	var uv := {"sparse_grass": 0.22, "withered_grass": 0.22, "brown_mud_dry": 0.25, "rocky_trail": 0.25,
		"dry_ground_rocks": 0.22, "rock_face": 0.12}
	for i in TEXTURES.size():
		var ta := Terrain3DTextureAsset.new()
		ta.name = TEXTURES[i]
		ta.id = i
		ta.albedo_texture = load("res://assets/terrain/%s_albedo_h.png" % TEXTURES[i])
		ta.normal_texture = load("res://assets/terrain/%s_normal_r.png" % TEXTURES[i])
		ta.uv_scale = uv[TEXTURES[i]]
		# Pull the warm, orange photos towards a neutral dry-grass palette (A3: no orange cast).
		ta.albedo_color = {"withered_grass": Color(0.86, 0.88, 0.84), "dry_ground_rocks": Color(0.8, 0.82, 0.84),
			"rock_face": Color(0.82, 0.84, 0.88), "brown_mud_dry": Color(0.92, 0.93, 0.93)}.get(TEXTURES[i], Color.WHITE)
		ta.detiling_rotation = 0.4
		ta.detiling_shift = 0.25
		assets.set_texture_asset(i, ta)
	var mat := Terrain3DMaterial.new()
	mat.world_background = 2  # NOISE: distant hills beyond the regions
	mat.macro_variation_enabled = true
	mat.dual_scaling_enabled = false
	mat.auto_shader_enabled = false
	_own(terrain)
	# Assigned inside the world: Terrain3D initialises its data on these setters.
	terrain.material = mat
	terrain.assets = assets
	await process_frame
	terrain.data_directory = TERRAIN_DIR  # (emptied above) runs Terrain3D's initialisation once in the world
	# Collision settings live in a subsystem that only exists once initialised.
	terrain.collision_mode = 3  # FULL_GAME: NPCs far from the camera also stand on it
	terrain.collision_layer = 1
	terrain.collision_mask = 0
	mat.set_shader_param("world_noise_height", 28.0)
	mat.set_shader_param("world_noise_scale", 4.0)
	mat.set_shader_param("region_blend", 0.6)
	mat.set_shader_param("macro_variation1", Color(0.93, 0.95, 0.9))
	mat.set_shader_param("macro_variation2", Color(1.0, 0.96, 0.92))
	mat.set_shader_param("blend_sharpness", 0.75)

	var n := int(T_HALF * 2.0 / SPACING)
	var hmap := Image.create_empty(n, n, false, Image.FORMAT_RF)
	var cmap := Image.create_empty(n, n, false, Image.FORMAT_RF)
	var colors := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for j in n:
		for i in n:
			heights[j * n + i] = _height(-T_HALF + i * SPACING, -T_HALF + j * SPACING)
	for j in n:
		for i in n:
			var x := -T_HALF + i * SPACING
			var z := -T_HALF + j * SPACING
			var h := heights[j * n + i]
			hmap.set_pixel(i, j, Color(h, 0, 0))
			var hx := heights[j * n + mini(i + 1, n - 1)] - heights[j * n + maxi(i - 1, 0)]
			var hz := heights[mini(j + 1, n - 1) * n + i] - heights[maxi(j - 1, 0) * n + i]
			var slope := Vector2(hx, hz).length() / (2.0 * SPACING)
			var t := _texture_at(x, z, h, slope)
			var bits: int = Terrain3DUtil.enc_base(t[0]) | Terrain3DUtil.enc_overlay(t[1]) | Terrain3DUtil.enc_blend(t[2])
			bits |= Terrain3DUtil.enc_uv_rotation(rng.randi_range(0, 15))
			cmap.set_pixel(i, j, Color(Terrain3DUtil.as_float(bits), 0, 0))
			var v := 0.9 + patches.get_noise_2d(x * 2.5, z * 2.5) * 0.12
			colors.set_pixel(i, j, Color(v, v * 0.99, v * 0.97, 0.5))
	terrain.data.import_images([hmap, cmap, colors], Vector3(-T_HALF, 0, -T_HALF), 0.0, 1.0)
	terrain.data.update_maps()
	for c in [Vector3(-16, 0, 0), Vector3(0, 0, 0), Vector3(40, 0, 50)]:
		print("terrain h(%s) = %.2f (expected %.2f)" % [c, terrain.data.get_height(c), _height(c.x, c.z)])


func ground(x: float, z: float) -> float:
	var h := terrain.data.get_height(Vector3(x, 0, z))
	return 0.0 if is_nan(h) else h


# --- Buildings ------------------------------------------------------------------------

## Valle Seco house shell (8 × 6 × 3 m, 0.3 m walls, door on local +X) as invisible colliders,
## plus the detailed model [param model] (tools/art/build_houses.py).
func house(name: String, center: Vector3, yaw: float, model: String, gabled: bool) -> Node3D:
	var g := Node3D.new()
	g.name = name
	g.position = center
	g.rotation_degrees.y = yaw
	_own(g, get_node_or_null_root("Buildings"))
	visual_walls = false
	var w := 8.0
	var d := 6.0
	var h := 3.0
	var sides := [
		["S", Vector3(0, 0, d * 0.5), w, false], ["E", Vector3(w * 0.5, 0, 0), d, true],
		["N", Vector3(0, 0, -d * 0.5), w, false], ["W", Vector3(-w * 0.5, 0, 0), d, true],
	]
	for i in 4:
		var sd: Array = sides[i]
		if i == 1:
			_wall_with_opening(g, "Wall" + sd[0], sd[1], sd[2], h, 0.3, 1.2, 2.1, 0.0, sd[3], true)
		else:
			_wall_with_opening(g, "Wall" + sd[0], sd[1], sd[2], h, 0.3, 1.2, 1.0, 1.0, sd[3])
	visual_walls = true
	if gabled:
		var pitch := 24.0
		var half_span := 3.6
		for s: float in [-1.0, 1.0]:
			box("Roof" + ("S" if s > 0 else "N"), Vector3(9.0, 0.2, half_span / cos(deg_to_rad(pitch))),
				Vector3(0, h + 0.15 + (3.15 - half_span * 0.5) * tan(deg_to_rad(pitch)), s * half_span * 0.5), "wood", g,
				Vector3(s * pitch, 0, 0), true, false)
	else:
		box("Roof", Vector3(8.45, 0.25, 6.45), Vector3(0, h + 0.125, 0), "wood", g, Vector3.ZERO, true, false)
		for s: float in [-1.0, 1.0]:  # parapets
			box("ParapetZ%d" % int(s), Vector3(8.3, 0.5, 0.2), Vector3(0, h + 0.5, s * 3.05), "wood", g, Vector3.ZERO, true, false)
			box("ParapetX%d" % int(s), Vector3(0.2, 0.5, 5.9), Vector3(s * 4.05, h + 0.5, 0), "wood", g, Vector3.ZERO, true, false)
	var mdl: Node3D = (load(M + "buildings/%s.gltf" % model) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	mdl.name = "Model"
	g.add_child(mdl)
	mdl.owner = scene_root
	reverb_area("Reverb", Vector3(7.4, h, 5.4), Vector3(0, h * 0.5, 0), g)
	return g


func get_node_or_null_root(n: String) -> Node3D:
	var x := scene_root.get_node_or_null(n) as Node3D
	return x if x else group(n)


func _houses() -> void:
	house("HouseW2", Vector3(-16, 0, 0), 0.0, "house_a", true)
	house("HouseE2", Vector3(16, 0, 0), 180.0, "house_b", false)


## Loose props (see scripts/world/breakable.gd): asset -> [kind, hit points]. They move when shot
## or when what holds them up breaks; INF hit points: they move but never break.
const BREAKABLE := {
	"painted_wooden_table": ["wood", 110.0], "painted_wooden_bench": ["wood", 90.0],
	"painted_wooden_shelves": ["wood", 100.0], "vintage_wooden_drawer_01": ["wood", 120.0],
	"painted_wooden_cabinet": ["wood", 140.0], "wooden_bookshelf_worn": ["wood", 140.0], "wooden_ladder": ["wood", 60.0],
	"old_gas_mask": ["plastic", 10.0], "metal_toolbox": ["metal_light", 45.0], "ammo_box": ["metal_light", 50.0],
	"compost_bag_02": ["cardboard", 20.0],
	"metal_jerrycan_green": ["metal", INF], "barrel_03": ["metal", INF], "metal_trash_can": ["metal", INF],
	"old_tyre": ["plastic", INF], "rusted_wheel_rim_01": ["metal", INF], "propane_tank": ["metal", INF],
	"hand_truck": ["metal", INF],
	"wooden_crate_01": ["wood", 60.0], "wooden_crate_02": ["wood", 60.0], "old_military_crate": ["wood", 90.0],
	"ceramic_vase_01": ["ceramic", 1.0], "planter_pot_clay": ["ceramic", 1.0], "jug_01": ["ceramic", 1.0],
	"wooden_bucket_02": ["wood", 25.0], "wicker_basket_01": ["wood", 15.0], "cardboard_box_01": ["cardboard", 10.0],
	"plastic_crate_01": ["plastic", 30.0], "plastic_monobloc_chair_01": ["plastic", 35.0],
	"painted_wooden_chair_01": ["wood", 45.0], "painted_wooden_stool": ["wood", 35.0],
	"russian_food_cans_01": ["metal_light", 1.0], "medical_box": ["plastic", 15.0],
}


## Static model with an optional box collider fitted to its bounds.
func place(path: String, pos: Vector3, yaw := 0.0, collide := true, parent: Node3D = null, on_ground := true, scale := 1.0) -> Node3D:
	var holder := parent if parent else get_node_or_null_root("Props")
	var inst: Node3D = (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	inst.name = _unique(path.get_file().get_basename().to_pascal_case())
	var world := parent == null or parent.transform == Transform3D.IDENTITY
	var p := pos
	if on_ground and world:
		p.y += ground(pos.x, pos.z)
	inst.position = p
	inst.rotation_degrees.y = yaw
	inst.scale = Vector3.ONE * scale
	holder.add_child(inst)
	inst.owner = scene_root
	var asset := path.get_file().get_basename().trim_suffix("_1k").trim_suffix("_2k")
	if BREAKABLE.has(asset):
		collide = true  # breakables need a body to be shot
	if collide:
		var aabb := _bounds_of(inst)
		var body: PhysicsBody3D = RigidBody3D.new() if BREAKABLE.has(asset) else StaticBody3D.new()
		body.name = String(inst.name) + "Collision"
		body.transform = Transform3D(inst.basis.orthonormalized(), inst.position)
		var cs := CollisionShape3D.new()
		cs.name = "Shape"
		var shape := BoxShape3D.new()
		shape.size = aabb.size
		cs.shape = shape
		cs.position = aabb.get_center()
		body.add_child(cs)
		if BREAKABLE.has(asset):
			body.set_script(load("res://scripts/world/breakable.gd"))
			body.set("kind", BREAKABLE[asset][0])
			body.set("hit_points", BREAKABLE[asset][1])
			body.set("freeze", true)
		_own(body, holder)
		if BREAKABLE.has(asset):
			body.set("model", body.get_path_to(inst))
		var m := BoxMesh.new()
		m.size = aabb.size
		nav_sources.append([cs, m])
	if world:
		_blockers.append([Vector2(pos.x, pos.z), 0.8])
	return inst


var _names := {}


func _unique(base: String) -> String:
	_names[base] = int(_names.get(base, 0)) + 1
	return base + str(_names[base])


## Local-space bounds of all meshes below [param n] (in n's parent space without n's transform).
func _bounds_of(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var c: Node = mi
		while c != n:
			xf = (c as Node3D).transform * xf
			c = c.get_parent()
		var b := xf * mi.mesh.get_aabb()
		b.position *= n.scale
		b.size *= n.scale
		out = b if first else out.merge(b)
		first = false
	return out


func _square() -> void:
	var g := get_node_or_null_root("Square")
	place(M + "buildings/well.gltf", Vector3(-6, 0, 10), 15.0, true, g)
	var wa := place(M + "buildings/stone_wall.gltf", Vector3(7, 0, -12), 0.0, true, g)
	wa.scale = Vector3(1.5, 1.0, 1.0)
	_fix_collision(wa, g)
	var wb := place(M + "buildings/stone_wall.gltf", Vector3(-7, 0, -6), 90.0, true, g)
	wb.scale = Vector3(1.25, 1.0, 1.0)
	_fix_collision(wb, g)
	# Yard wall south of HouseW2, with a gap for a gate
	place(M + "buildings/stone_wall.gltf", Vector3(-22.5, 0, 6.6), 0.0, true, g)
	place(M + "buildings/stone_wall.gltf", Vector3(-15.8, 0, 6.6), 0.0, true, g, true, 0.6)


## Re-fits a placed model's collider after changing its scale.
func _fix_collision(inst: Node3D, holder: Node3D) -> void:
	var body := holder.get_node(NodePath(String(inst.name) + "Collision")) as StaticBody3D
	body.transform = Transform3D(inst.basis.orthonormalized(), inst.position)
	var cs := body.get_node("Shape") as CollisionShape3D
	var aabb := _bounds_of(inst)
	(cs.shape as BoxShape3D).size = aabb.size
	cs.position = aabb.get_center()
	for e: Array in nav_sources:
		if e[0] == cs:
			(e[1] as BoxMesh).size = aabb.size


func _props_outside() -> void:
	var p := M + "props/%s/%s.gltf"
	var pr := func(n: String) -> String: return p % [n, n]
	# HouseW2 (family house, door to the east): ladder, pots, firewood corner, cart
	place(pr.call("wooden_ladder"), Vector3(-20.5, 0, -3.35), 0.0, false)
	place(pr.call("planter_pot_clay"), Vector3(-11.4, 0, 1.6), 0.0, false)
	place(pr.call("planter_pot_clay"), Vector3(-11.5, 0, -1.4), 40.0, false)
	place(pr.call("wooden_bucket_02"), Vector3(-11.6, 0, 2.3), 0.0, false)
	place(pr.call("hand_truck"), Vector3(-19.5, 0, 4.4), 120.0)
	place(pr.call("compost_bag_02"), Vector3(-13.0, 0, -3.8), 10.0, false)
	place(pr.call("wicker_basket_01"), Vector3(-12.2, 0, -3.7), 0.0, false)
	place(pr.call("old_tyre"), Vector3(-21.0, 0, 4.0), 0.0, false)
	place(pr.call("painted_wooden_bench"), Vector3(-11.3, 0, -2.2), 90.0)
	# HouseE2 (shop taken over by the militia): sandbag-free stockpile under the awning
	place(pr.call("barrel_03"), Vector3(10.6, 0, -2.1), 0.0)
	place(pr.call("barrel_03"), Vector3(10.4, 0, -2.9), 30.0)
	place(pr.call("metal_jerrycan_green"), Vector3(11.2, 0, 1.9), 80.0, false)
	place(pr.call("metal_jerrycan_green"), Vector3(11.0, 0, 2.4), 95.0, false)
	place(pr.call("plastic_crate_01"), Vector3(11.4, 0, -3.8), 10.0)
	place(pr.call("old_military_crate"), Vector3(18.0, 0, 4.0), 5.0)
	place(pr.call("wooden_crate_01"), Vector3(19.6, 0, 4.1), -8.0)
	place(pr.call("wooden_crate_02"), Vector3(19.5, 0.0, 4.0), 20.0, false, null, true, 1.0).position.y += 0.6
	place(pr.call("propane_tank"), Vector3(20.6, 0, -3.6), 0.0)
	place(pr.call("metal_trash_can"), Vector3(12.2, 0, 3.5), 0.0)
	place(pr.call("utility_box_01"), Vector3(12.0, 1.4, -2.6), 90.0, false, null, false)
	place(pr.call("plastic_monobloc_chair_01"), Vector3(10.9, 0, 0.8), 70.0)
	place(pr.call("portable_generator"), Vector3(20.8, 0, 2.2), 90.0)
	# Street: parked car, lamp, checkpoint barriers to the north, rubbish
	place(pr.call("covered_car"), Vector3(6.6, 0, -6.5), 3.0)
	place(pr.call("street_lamp_02"), Vector3(4.6, 0, 5.0), -90.0)
	place(pr.call("concrete_road_barrier_02"), Vector3(-1.6, 0, -27.0), 0.0)
	place(pr.call("concrete_road_barrier_02"), Vector3(2.4, 0, -31.0), 8.0)
	place(pr.call("cardboard_box_01"), Vector3(5.2, 0, -2.0), 30.0, false)
	place(pr.call("rusted_wheel_rim_01"), Vector3(8.2, 0, -9.8), 0.0, false)
	place(pr.call("wooden_crate_01"), Vector3(-4.6, 0, -9.0), 15.0)


func _props_inside() -> void:
	var p := M + "props/%s/%s.gltf"
	var pr := func(n: String) -> String: return p % [n, n]
	# HouseW2 interior (house frame: inner ±3.85 × ±2.85, door on +X, windows on the other walls)
	var a := scene_root.get_node("Buildings/HouseW2") as Node3D
	var ia := Node3D.new()
	ia.name = "Interior"
	ia.position.y = 0.03
	_own(ia, a)
	place(pr.call("painted_wooden_table"), Vector3(-0.6, 0, 0.4), 90.0, true, ia)
	place(pr.call("painted_wooden_chair_01"), Vector3(-0.6, 0, 1.3), 180.0, true, ia)
	place(pr.call("painted_wooden_chair_01"), Vector3(-1.5, 0, 0.2), 95.0, true, ia)
	place(pr.call("jug_01"), Vector3(-0.5, 0.0, 0.3), 0.0, false, ia).position.y = 0.78
	place(pr.call("ceramic_vase_01"), Vector3(-0.8, 0.0, 0.7), 0.0, false, ia).position.y = 0.78
	place(pr.call("old_bed_frame"), Vector3(-2.6, 0, -1.7), 90.0, true, ia)
	place(pr.call("painted_wooden_cabinet"), Vector3(1.6, 0, -2.55), 0.0, true, ia)
	place(pr.call("wooden_bookshelf_worn"), Vector3(-3.6, 0, 1.9), 90.0, true, ia)
	place(pr.call("vintage_wooden_drawer_01"), Vector3(2.6, 0, 2.55), 180.0, true, ia)
	place(pr.call("painted_wooden_stool"), Vector3(2.2, 0, 1.6), 30.0, false, ia)
	place(pr.call("wicker_basket_01"), Vector3(3.2, 0, -2.2), 0.0, false, ia)
	# HouseE2 interior (rotated 180°: local +X still the door)
	var b := scene_root.get_node("Buildings/HouseE2") as Node3D
	var ib := Node3D.new()
	ib.name = "Interior"
	ib.position.y = 0.03
	_own(ib, b)
	place(pr.call("WoodenTable_01"), Vector3(-1.4, 0, -1.9), 0.0, true, ib)
	place(pr.call("metal_toolbox"), Vector3(-1.8, 0, -1.9), 20.0, false, ib).position.y = 0.76
	place(pr.call("old_gas_mask"), Vector3(-1.0, 0, -1.8), 60.0, false, ib).position.y = 0.76
	place(pr.call("medical_box"), Vector3(-0.8, 0, -2.1), 0.0, false, ib).position.y = 0.76
	place(pr.call("plastic_monobloc_chair_01"), Vector3(-1.3, 0, -1.0), 190.0, true, ib)
	place(pr.call("painted_wooden_shelves"), Vector3(-3.55, 0, 1.6), 90.0, true, ib)
	place(pr.call("russian_food_cans_01"), Vector3(-3.5, 0, 1.6), 0.0, false, ib).position.y = 0.95
	place(pr.call("ammo_box"), Vector3(2.6, 0, 2.3), 10.0, false, ib)
	place(pr.call("ammo_box"), Vector3(2.4, 0, 1.8), -15.0, false, ib)
	place(pr.call("old_military_crate"), Vector3(-2.8, 0, -2.2), 0.0, true, ib)
	place(pr.call("cardboard_box_01"), Vector3(1.0, 0, 2.4), 25.0, false, ib)
	place(pr.call("cardboard_box_01"), Vector3(1.5, 0, 2.5), -10.0, false, ib)
	place(pr.call("metal_jerrycan_green"), Vector3(3.3, 0, -2.4), 0.0, false, ib)


# --- Vegetation and rocks -------------------------------------------------------------

func _free(x: float, z: float, margin := 1.0) -> bool:
	var p := Vector2(x, z)
	if _road_dist(x, z) < 4.5 + margin:
		return false
	for pad: Array in _pads:
		if _rect_dist(p, pad[0], pad[1]) < margin + 0.5:
			return false
	for b: Array in _blockers:
		if p.distance_to(b[0]) < b[1] + margin:
			return false
	return true


func _trees_and_rocks() -> void:
	var g := get_node_or_null_root("Vegetation")
	var v := M + "vegetation/%s.gltf"
	var r := M + "rocks/%s.gltf"
	# Hand-placed trees that frame the street
	var hand := [
		["searsia_burchellii/searsia_burchellii_large", Vector3(-26, 0, -6)], ["searsia_burchellii/searsia_burchellii_medium", Vector3(-9.5, 0, -11)],
		["island_tree_02/island_tree_02", Vector3(25, 0, 9)], ["searsia_lucida/searsia_lucida_e", Vector3(-25, 0, 12)],
		["searsia_burchellii/searsia_burchellii_medium", Vector3(24, 0, -10)], ["dead_tree_trunk_02/dead_tree_trunk_02", Vector3(9, 0, 17)],
		["searsia_lucida/searsia_lucida_c", Vector3(-12, 0, 20)], ["island_tree_02/island_tree_02", Vector3(-30, 0, -22)],
	]
	for t: Array in hand:
		_tree(v % t[0], t[1], rng.randf_range(0, 360), g)
	# Trees scattered on the slopes
	var kinds := ["searsia_burchellii/searsia_burchellii_large", "searsia_burchellii/searsia_burchellii_medium",
		"searsia_lucida/searsia_lucida_e", "searsia_lucida/searsia_lucida_c", "island_tree_02/island_tree_02",
		"dead_tree_trunk_02/dead_tree_trunk_02"]
	var placed := 0
	var tries := 0
	while placed < 55 and tries < 3000:
		tries += 1
		var x := rng.randf_range(-T_HALF + 8, T_HALF - 8)
		var z := rng.randf_range(-T_HALF + 8, T_HALF - 8)
		if absf(x) < 30 and absf(z) < 36:
			continue
		if not _free(x, z, 4.0) or hills.get_noise_2d(x * 2.0, z * 2.0) < -0.1:
			continue
		var k: String = kinds[mini(rng.randi_range(0, kinds.size()), kinds.size() - 1)]
		_tree(v % k, Vector3(x, 0, z), rng.randf_range(0, 360), g, rng.randf_range(0.8, 1.2))
		placed += 1
	# Rocks and boulders, with colliders, mostly on the slopes
	var rocks := ["rock_07/rock_07", "rock_09/rock_09", "namaqualand_boulder_02/namaqualand_boulder_02",
		"namaqualand_boulder_04/namaqualand_boulder_04", "stone_01/stone_01", "rock_face_01/rock_face_01"]
	placed = 0
	tries = 0
	while placed < 45 and tries < 3000:
		tries += 1
		var x := rng.randf_range(-PLAY_HALF - 30, PLAY_HALF + 30)
		var z := rng.randf_range(-PLAY_HALF - 30, PLAY_HALF + 30)
		if absf(x) < 14 and absf(z) < 22:
			continue
		if not _free(x, z, 1.5):
			continue
		var k: String = rocks[rng.randi_range(0, rocks.size() - 1)]
		var s := rng.randf_range(0.6, 1.4) if not k.begins_with("rock_face") else rng.randf_range(0.5, 0.9)
		var inst := place(r % k, Vector3(x, 0, z), rng.randf_range(0, 360), true, g, true, s)
		inst.position.y -= 0.15 * s  # bed it into the ground
		_fix_collision(inst, g)
		placed += 1


func _tree(path: String, pos: Vector3, yaw: float, parent: Node3D, s := 1.0) -> void:
	var inst: Node3D = (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	inst.name = _unique("Tree")
	inst.position = Vector3(pos.x, ground(pos.x, pos.z) - 0.05, pos.z)
	inst.rotation_degrees.y = yaw
	inst.scale = Vector3.ONE * s
	parent.add_child(inst)
	inst.owner = scene_root
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		mi.add_to_group("vegetation", true)
	# Trunk collider
	var body := StaticBody3D.new()
	body.name = String(inst.name) + "Collision"
	body.position = inst.position + Vector3(0, 1.5, 0)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var shape := CylinderShape3D.new()
	shape.radius = 0.22 * s
	shape.height = 3.0
	cs.shape = shape
	body.add_child(cs)
	_own(body, parent)
	nav_sources.append([cs, _cyl_mesh(shape.radius, shape.height)])
	_blockers.append([Vector2(pos.x, pos.z), 2.5 * s])


func _cyl_mesh(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 8
	return m


## Grass, weeds, shrubs and pebbles through the Terrain3D instancer (chunked MultiMeshes with
## per-mesh visibility ranges).
func _ground_cover() -> void:
	var v := M + "vegetation/%s.gltf"
	var kinds := [
		# [path, lod0 range (m), shadows, per-m² density, scale range, where]
		["grass_bermuda_01/grass_bermuda_01_medium_a", 40.0, false, 1.2, Vector2(1.0, 1.6), "grass"],
		["grass_bermuda_01/grass_bermuda_01_medium_c", 40.0, false, 1.2, Vector2(1.0, 1.6), "grass"],
		["grass_bermuda_01/grass_bermuda_01_medium_e", 40.0, false, 1.2, Vector2(1.0, 1.6), "grass"],
		["grass_bermuda_01/grass_bermuda_01_dead_a", 40.0, false, 0.35, Vector2(0.9, 1.3), "dry"],
		["grass_bermuda_01/grass_bermuda_01_small_b", 35.0, false, 0.4, Vector2(0.9, 1.2), "edge"],
		["grass_medium_01/grass_medium_01_tall_a", 45.0, false, 0.35, Vector2(0.8, 1.3), "grass"],
		["grass_medium_01/grass_medium_01_tall_b", 45.0, false, 0.25, Vector2(0.8, 1.3), "dry"],
		["grass_medium_01/grass_medium_01_small_a", 40.0, false, 0.15, Vector2(0.8, 1.2), "grass"],
		["grass_medium_01/grass_medium_01_mid_b", 45.0, false, 0.08, Vector2(0.8, 1.1), "grass"],
		["weed_plant_02/weed_plant_02_a", 45.0, false, 0.015, Vector2(0.8, 1.2), "edge"],
		["dandelion_01/dandelion_01_c", 35.0, false, 0.01, Vector2(0.8, 1.2), "grass"],
		["nettle_plant/nettle_plant_small_a", 45.0, false, 0.01, Vector2(0.8, 1.1), "edge"],
		["shrub_03/shrub_03_a", 110.0, true, 0.006, Vector2(0.7, 1.2), "any"],
		["shrub_02/shrub_02_b", 110.0, true, 0.005, Vector2(0.7, 1.2), "any"],
		["wild_rooibos_bush/wild_rooibos_bush_d", 100.0, true, 0.006, Vector2(0.8, 1.3), "any"],
		["dry_branches_medium_01/dry_branches_medium_01_a", 60.0, false, 0.002, Vector2(0.8, 1.2), "any"],
		["../rocks/namaqualand_stones_01/namaqualand_stones_01_a", 50.0, false, 0.004, Vector2(0.6, 1.2), "any"],
		["../rocks/namaqualand_stones_01/namaqualand_stones_01_c", 50.0, false, 0.004, Vector2(0.6, 1.2), "any"],
	]
	var assets := terrain.assets
	var reach := 96.0  # dense cover only around the playable area
	for id in kinds.size():
		var k: Array = kinds[id]
		var ma := Terrain3DMeshAsset.new()
		ma.name = String(k[0]).get_file()
		ma.scene_file = load(v % k[0])
		ma.lod0_range = k[1]
		ma.fade_margin = 6.0
		ma.cast_shadows = RenderingServer.SHADOW_CASTING_SETTING_ON if k[2] else RenderingServer.SHADOW_CASTING_SETTING_OFF
		assets.set_mesh_asset(id, ma)
	for id in kinds.size():
		var k: Array = kinds[id]
		var xforms: Array[Transform3D] = []
		var cols := PackedColorArray()
		var area := (reach * 2.0) * (reach * 2.0)
		var count := int(area * float(k[3]))
		for i in count:
			var x := rng.randf_range(-reach, reach)
			var z := rng.randf_range(-reach, reach)
			var where: String = k[5]
			var rd := _road_dist(x, z)
			var near_house := _rect_dist(Vector2(x, z), Vector2(-16, 0), Vector2(4.4, 3.4)) < 0.2 \
				or _rect_dist(Vector2(x, z), Vector2(16, 0), Vector2(4.4, 3.4)) < 0.2
			if near_house or rd < 3.6:
				continue
			var n := patches.get_noise_2d(x, z) * 0.5 + 0.5
			var trampled := 1.0 - smoothstep(2.0, 12.0, _rect_dist(Vector2(x, z), Vector2.ZERO, Vector2(18, 12)))
			var keep := 1.0
			match where:
				"grass":
					keep = smoothstep(0.25, 0.6, n) * (1.0 - trampled * 0.85)
				"dry":
					keep = (1.0 - smoothstep(0.3, 0.6, n)) * (1.0 - trampled * 0.6)
				"edge":
					keep = 1.0 if rd < 7.0 or trampled > 0.3 else 0.35
				"any":
					keep = 1.0 - trampled * 0.9
			if rng.randf() > keep:
				continue
			if not (where in ["grass", "dry", "edge"]) and not _free(x, z, 0.5):
				continue
			var s := rng.randf_range(k[4].x, k[4].y)
			var y := ground(x, z)
			var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.85, 1.15), s))
			xforms.append(Transform3D(basis, Vector3(x, y - 0.02, z)))
			var tint := rng.randf_range(0.85, 1.05)
			cols.append(Color(tint, tint, tint * 0.95))
		terrain.instancer.add_transforms(id, xforms, cols, true)
		print("%s: %d instances" % [String(k[0]).get_file(), xforms.size()])


# --- People ------------------------------------------------------------------------

## Eight Dorrak militia hold the street; the player comes in alone from the south.
func _people() -> void:
	var g := group("People")
	var route := markers("SentryRoute", [Vector3(4, 0, -22), Vector3(-3, 0, -34), Vector3(6, 0, -40)], g)
	npc("Sentry", "dorrak_militia_rifleman", Vector3(4, 0, -22), g, {"patrol_route": route})
	var street := markers("StreetRoute", [Vector3(1, 0, -12), Vector3(-1, 0, 6), Vector3(2, 0, -2)], g)
	npc("StreetPatrol", "dorrak_militia_rifleman", Vector3(1, 0, -12), g, {"patrol_route": street})
	var yard := markers("YardRoute", [Vector3(-10, 0, -9), Vector3(-20, 0, -8), Vector3(-11, 0, -14)], g)
	npc("YardPatrol", "dorrak_militia_recruit", Vector3(-10, 0, -9), g, {"patrol_route": yard})
	npc("ShopGuard", "dorrak_militia_veteran", Vector3(9.2, 0, 1.6), g)
	npc("ShopInside", "dorrak_militia_recruit", Vector3(17.5, 0, 1.2), g)
	npc("HouseInside", "dorrak_militia_rifleman", Vector3(-17.5, 0, -1.0), g)
	npc("WellGuard", "dorrak_militia_recruit", Vector3(-4.5, 0, 8.0), g)
	npc("Lookout", "dorrak_militia_marksman", Vector3(-2, 0, -30), g)


func _player() -> void:
	var spawn := Marker3D.new()
	spawn.name = "PlayerSpawn"
	# The player starts alone, ~60 m south of the militia, behind a tall L of dry-stone wall that
	# hides them from the whole street (the lookout included); peek over the low end or round the side.
	spawn.position = Vector3(1.5, 0.05, 52)
	_own(spawn)
	var cover := get_node_or_null_root("StartCover")
	var front := place(M + "buildings/stone_wall.gltf", Vector3(1.5, 0, 49.5), 0.0, true, cover)
	front.scale = Vector3(1.6, 1.85, 1.2)
	_fix_collision(front, cover)
	var side := place(M + "buildings/stone_wall.gltf", Vector3(-1.9, 0, 51.5), 90.0, true, cover)
	side.scale = Vector3(1.0, 1.85, 1.2)
	_fix_collision(side, cover)
	place(M + "buildings/stone_wall.gltf", Vector3(6.6, 0, 49.8), -8.0, true, cover)
	var player: Node3D = load("res://scenes/player/player.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = spawn.position
	scene_root.add_child(player)
	player.owner = scene_root
	for p in ["res://scenes/ui/hud.tscn", "res://scenes/ui/pause_menu.tscn"]:
		var n: Node = load(p).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		scene_root.add_child(n)
		n.owner = scene_root


func _bounds() -> void:
	var g := group("Bounds")
	for s: float in [-1.0, 1.0]:
		box("BoundX%d" % int(s), Vector3(0.5, 40, PLAY_HALF * 2), Vector3(s * PLAY_HALF, 10, 0), "wood", g, Vector3.ZERO, true, false)
		box("BoundZ%d" % int(s), Vector3(PLAY_HALF * 2, 40, 0.5), Vector3(0, 10, s * PLAY_HALF), "wood", g, Vector3.ZERO, true, false)
	# The bounds are not walkable surfaces
	nav_sources = nav_sources.filter(func(e: Array) -> bool: return not String((e[0] as Node).get_parent().name).begins_with("Bound"))


func _benchmark() -> void:
	var g := markers("BenchmarkPath", [
		Vector3(1.5, 1.7, 30), Vector3(0, 1.7, 8), Vector3(-10, 1.7, -2), Vector3(-16, 1.7, 0),
		Vector3(-9, 1.7, -14), Vector3(10, 1.7, -14), Vector3(16, 1.7, 0), Vector3(8, 1.7, 14),
		Vector3(0, 1.7, -40), Vector3(1.5, 1.7, 30),
	])
	var auto := Node.new()
	auto.name = "DevAutomation"
	auto.set_script(load("res://scripts/core/dev_automation.gd"))
	_own(auto)
	auto.set("path_root", g)
