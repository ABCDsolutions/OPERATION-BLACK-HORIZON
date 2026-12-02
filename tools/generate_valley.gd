extends "res://tools/map_builder.gd"
## Generates res://scenes/maps/valley.tscn: "Valle Seco", the 400 × 400 m
## semi-rural map of the first vertical slice (M7). Village on the road,
## a farm to the east, woods to the west, a watchtower hill to the north-west
## and a ridge south of the village to observe from.
## Run: godot --headless --path . --script res://tools/generate_valley.gd
##
## Layout (north = -Z, 1 unit = 1 m):
##   insertion (0, 170) · ridge (-30, 70) · village (0, 0) · checkpoint (0, -45)
##   farm (120, -40) · woods x -170..-60 · tower hill (-90, -110) · LZ (90, 150)

const OUT := "res://scenes/maps/valley.tscn"
const HALF := 200.0

var rng := RandomNumberGenerator.new()
## Positions already used by buildings (centre, radius) to keep scatter clear.
var _clear_zones: Array = []


func _initialize() -> void:
	rng.seed = 4021
	scene_root = Node3D.new()
	scene_root.name = "Valley"
	_materials()
	_extra_materials()
	_environment()
	_ground_and_roads()
	_ridge()
	_village()
	_farm()
	_tower_hill()
	_field_walls()
	_woods()
	_enemies()
	_civilians()
	_anchors()
	_player_and_squad()
	_benchmark()
	_navigation()
	var err := save_scene(OUT)
	quit(0 if err == OK else 1)


## The valley uses the project's own textures (M11); the test range keeps
## the metric grid for measuring.
func _extra_materials() -> void:
	mats["grass"] = _tex_mat("ground", 4.0)
	mats["ground"] = _tex_mat("ground", 4.0)
	mats["road"] = _tex_mat("concrete", 3.0, Color(0.95, 0.85, 0.7), 1.0)
	mats["wall"] = _tex_mat("plaster", 2.0)
	mats["plaster"] = _tex_mat("plaster", 2.0)
	mats["roof"] = _tex_mat("wood", 2.0, Color(0.75, 0.45, 0.38))
	mats["stone"] = _tex_mat("stone", 1.5)
	mats["concrete"] = _tex_mat("concrete", 2.5)
	mats["wood"] = _tex_mat("wood", 1.5)
	mats["leaves"] = _tex_mat("leaves", 1.5, Color.WHITE, 1.0)
	mats["bark"] = _tex_mat("bark", 1.0, Color.WHITE, 1.0)
	var hay := StandardMaterial3D.new()
	hay.albedo_color = Color(0.75, 0.65, 0.35)
	hay.roughness = 1.0
	mats["hay"] = hay


# --- Terrain ---------------------------------------------------------------------

func _ground_and_roads() -> void:
	box("Ground", Vector3(HALF * 2, 1, HALF * 2), Vector3(0, -0.5, 0), "grass")
	for i in 4:
		var horizontal := i < 2
		var s := Vector3(HALF * 2, 4, 2) if horizontal else Vector3(2, 4, HALF * 2)
		var p := Vector3(0, 2, (HALF - 1) * (1 if i == 0 else -1)) if horizontal else Vector3((HALF - 1) * (1 if i == 2 else -1), 2, 0)
		box("Berm%d" % i, s, p, "stone")
	var g := group("Roads")
	box("MainRoad", Vector3(6, 0.02, HALF * 2 - 4), Vector3(0, 0.01, 0), "road", g, Vector3.ZERO, false)
	box("FarmRoad", Vector3(110, 0.02, 5), Vector3(62, 0.01, -40), "road", g, Vector3.ZERO, false)


## Gentle ridge south of the village (12° slopes, 3 m high): the overlook.
func _ridge() -> void:
	var g := group("Ridge", Vector3(-30, 0, 70))
	var rise := 3.0
	var run := 14.0
	var width := 30.0
	# Wedges rise towards -Z: the south slope climbs north onto the top.
	wedge("SouthSlope", width, rise, run, Vector3(0, 0, 8 + run * 0.5), "grass", g)
	box("Top", Vector3(width, rise, 16), Vector3(0, rise * 0.5, 0), "grass", g)
	var north := wedge("NorthSlope", width, rise, run, Vector3(0, 0, -8 - run * 0.5), "grass", g)
	north.rotation_degrees.y = 180.0
	box("Rocks0", Vector3(2.5, 1.2, 1.8), Vector3(-6, rise + 0.6, -6), "stone", g)
	box("Rocks1", Vector3(1.8, 0.9, 1.4), Vector3(5, rise + 0.45, -6.5), "stone", g)
	_clear_zones.append([Vector3(-30, 0, 70), 26.0])


# --- Buildings -------------------------------------------------------------------

## Single-storey house: 4 walls with a doorway on [param door_side]
## (0 = south, 1 = east, 2 = north, 3 = west) and windows elsewhere.
func house(name: String, center: Vector3, door_side: int, parent: Node3D, w := 8.0, d := 6.0, h := 3.0) -> Node3D:
	var g := Node3D.new()
	g.name = name
	g.position = center
	_own(g, parent)
	var t := 0.3
	var sides := [
		["S", Vector3(0, 0, d * 0.5), w, false], ["E", Vector3(w * 0.5, 0, 0), d, true],
		["N", Vector3(0, 0, -d * 0.5), w, false], ["W", Vector3(-w * 0.5, 0, 0), d, true],
	]
	for i in 4:
		var sd: Array = sides[i]
		if i == door_side:
			_wall_with_opening(g, "Wall" + sd[0], sd[1], sd[2], h, t, 1.2, 2.1, 0.0, sd[3])
		else:
			_wall_with_opening(g, "Wall" + sd[0], sd[1], sd[2], h, t, 1.2, 1.0, 1.0, sd[3])
	box("Roof", Vector3(w + 0.6, 0.25, d + 0.6), Vector3(0, h + 0.125, 0), "roof", g)
	reverb_area("Reverb", Vector3(w - 0.6, h, d - 0.6), Vector3(0, h * 0.5, 0), g)
	_clear_zones.append([center, maxf(w, d) * 0.8])
	return g


func _village() -> void:
	var g := group("Buildings")
	var houses := [
		["HouseW1", Vector3(-16, 0, -25), 1], ["HouseW2", Vector3(-16, 0, 0), 1], ["HouseW3", Vector3(-16, 0, 25), 1],
		["HouseE1", Vector3(16, 0, -25), 3], ["HouseE2", Vector3(16, 0, 0), 3], ["HouseE3", Vector3(16, 0, 25), 3],
		["HouseFarW", Vector3(-38, 0, -10), 1], ["HouseFarE", Vector3(36, 0, 12), 3],
	]
	for hd: Array in houses:
		house(hd[0], hd[1], hd[2], g)
	# Well and low walls on the square
	box("Well", Vector3(2, 0.9, 2), Vector3(-6, 0.45, 10), "stone", g)
	box("SquareWallA", Vector3(6, 1.0, 0.5), Vector3(7, 0.5, -12), "stone", g)
	box("SquareWallB", Vector3(0.5, 1.0, 5), Vector3(-7, 0.5, -6), "stone", g)
	# Table with the radio in HouseE1 (intel objective)
	box("RadioTable", Vector3(1.4, 0.8, 0.8), Vector3(16, 0.4, -26.5), "wood", g)
	# Checkpoint at the north entrance
	var cp := group("CheckpointProps", Vector3(0, 0, -45))
	box("SandbagsW", Vector3(3.5, 1.1, 0.9), Vector3(-5, 0.55, 0), "hay", cp)
	box("SandbagsE", Vector3(3.5, 1.1, 0.9), Vector3(5, 0.55, 0), "hay", cp)
	box("Barrier", Vector3(5, 0.15, 0.15), Vector3(0, 1.0, 0), "accent", cp, Vector3.ZERO, false)
	box("Hut", Vector3(3, 2.6, 3), Vector3(8, 1.3, -4), "wood", cp)
	label3d("VALLE SECO", Vector3(0, 6, 40), g, 72)


func _farm() -> void:
	var g := group("FarmBuildings", Vector3(120, 0, -40))
	# Barn: 16 x 10, 5 m high, big doors on west and east.
	var barn := Node3D.new()
	barn.name = "Barn"
	_own(barn, g)
	_wall_with_opening(barn, "W", Vector3(-8, 0, 0), 10, 5, 0.4, 3.5, 3.2, 0.0, true)
	_wall_with_opening(barn, "E", Vector3(8, 0, 0), 10, 5, 0.4, 3.5, 3.2, 0.0, true)
	_wall_with_opening(barn, "N", Vector3(0, 0, -5), 16, 5, 0.4, 0.0, 0.0, 0.0, false)
	_wall_with_opening(barn, "S", Vector3(0, 0, 5), 16, 5, 0.4, 1.4, 1.0, 2.5, false)
	box("BarnRoof", Vector3(17, 0.3, 11), Vector3(0, 5.15, 0), "roof", barn)
	box("HayInside", Vector3(3, 1.6, 2), Vector3(3, 0.8, -2.5), "hay", barn)
	house("Farmhouse", Vector3(-4, 0, 16), 2, g)
	# Fenced yard (1.1 m stone walls) with gaps
	var walls := [
		[Vector3(-20, 0, -14), Vector3(20, 0, -14)], [Vector3(20, 0, -14), Vector3(20, 0, 4)],
		[Vector3(20, 0, 10), Vector3(20, 0, 26)], [Vector3(-20, 0, 26), Vector3(8, 0, 26)],
		[Vector3(-20, 0, -14), Vector3(-20, 0, -6)], [Vector3(-20, 0, 2), Vector3(-20, 0, 26)],
	]
	var i := 0
	for wv: Array in walls:
		var a: Vector3 = wv[0]
		var b: Vector3 = wv[1]
		var size := Vector3(absf(b.x - a.x) + 0.5, 1.1, 0.5) if absf(b.x - a.x) > 0.1 else Vector3(0.5, 1.1, absf(b.z - a.z) + 0.5)
		box("YardWall%d" % i, size, (a + b) * 0.5 + Vector3(0, 0.55, 0), "stone", g)
		i += 1
	for j in 5:
		box("Hay%d" % j, Vector3(1.6, 1.2, 1.6), Vector3(-14 + j * 3.2, 0.6, 20 - (j % 2) * 3), "hay", g)
	_clear_zones.append([Vector3(120, 0, -34), 30.0])


func _tower_hill() -> void:
	var g := group("TowerHill", Vector3(-90, 0, -110))
	var rise := 2.5
	wedge("HillS", 24, rise, 12, Vector3(0, 0, 10 + 6), "grass", g)
	box("HillTop", Vector3(24, rise, 20), Vector3(0, rise * 0.5, 0), "grass", g)
	var hn := wedge("HillN", 24, rise, 12, Vector3(0, 0, -10 - 6), "grass", g)
	hn.rotation_degrees.y = 180.0
	# Watchtower: 4 x 4 platform at 5 m above the hilltop, ramp from the south.
	var top := rise + 5.0
	for k in 4:
		var px := -1.8 if k % 2 == 0 else 1.8
		var pz := -1.8 if k < 2 else 1.8
		box("Post%d" % k, Vector3(0.3, 5, 0.3), Vector3(px, rise + 2.5, pz), "wood", g)
	box("Platform", Vector3(4.4, 0.25, 4.4), Vector3(0, top - 0.125, 0), "wood", g)
	box("Parapet", Vector3(4.4, 1.0, 0.15), Vector3(0, top + 0.5, -2.15), "wood", g)
	wedge("TowerRamp", 1.6, 5.0, 7.8, Vector3(0, rise, 2.2 + 3.9), "wood", g)
	_clear_zones.append([Vector3(-90, 0, -110), 22.0])


func _field_walls() -> void:
	var g := group("FieldWalls")
	var runs := [
		[Vector3(30, 0, 60), Vector3(80, 0, 60)], [Vector3(30, 0, 95), Vector3(70, 0, 95)],
		[Vector3(-70, 0, 120), Vector3(-30, 0, 120)], [Vector3(-60, 0, 20), Vector3(-60, 0, 50)],
		[Vector3(40, 0, -90), Vector3(90, 0, -90)], [Vector3(20, 0, -120), Vector3(20, 0, -80)],
	]
	var i := 0
	for r: Array in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var size := Vector3(absf(b.x - a.x), 1.0, 0.6) if absf(b.x - a.x) > 0.1 else Vector3(0.6, 1.0, absf(b.z - a.z))
		box("FieldWall%d" % i, size, (a + b) * 0.5 + Vector3(0, 0.5, 0), "stone", g)
		i += 1


## Trees (trunk collision, canopy visual only) and bushes (block movement and
## sight: stealth cover). Drawn with MultiMesh to keep draw calls low.
func _woods() -> void:
	var g := group("Vegetation")
	var trees: Array[Vector3] = []
	var bushes: Array[Vector3] = []
	# Dense wood in the west, scattered trees elsewhere.
	for i in 220:
		trees.append(Vector3(rng.randf_range(-185, -60), 0, rng.randf_range(-80, 150)))
	for i in 70:
		trees.append(Vector3(rng.randf_range(-185, 185), 0, rng.randf_range(-185, 185)))
	for i in 160:
		bushes.append(Vector3(rng.randf_range(-185, 185), 0, rng.randf_range(-185, 185)))
	for z: Array in [[Vector3(0, 0, 0), 42.0], [Vector3(0, 0, -45), 14.0], [Vector3(0, 0, 170), 16.0],
			[Vector3(90, 0, 150), 12.0], [Vector3(0, 0, -183), 12.0], [Vector3(-150, 0, 22), 8.0]]:
		_clear_zones.append(z)
	trees = _kept(trees)
	bushes = _kept(bushes)

	var body := StaticBody3D.new()
	body.name = "VegetationCollision"
	_own(body, g)
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 6.0
	trunk_mesh.radial_segments = 6
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 2.4
	canopy_mesh.height = 4.2
	canopy_mesh.radial_segments = 8
	canopy_mesh.rings = 4
	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 1.0
	bush_mesh.height = 1.5
	bush_mesh.radial_segments = 8
	bush_mesh.rings = 4
	var trunk_xf: Array[Transform3D] = []
	var canopy_xf: Array[Transform3D] = []
	var bush_xf: Array[Transform3D] = []
	var idx := 0
	for p in trees:
		var s := rng.randf_range(0.8, 1.3)
		trunk_xf.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), p + Vector3(0, 3.0 * s, 0)))
		canopy_xf.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(s, s, s)), p + Vector3(0, 6.2 * s, 0)))
		_collider(body, "Trunk%d" % idx, Vector3(0.45 * s, 6.0 * s, 0.45 * s), p + Vector3(0, 3.0 * s, 0))
		idx += 1
	idx = 0
	for p in bushes:
		var s := rng.randf_range(0.8, 1.4)
		bush_xf.append(Transform3D(Basis.from_scale(Vector3(s * 1.3, s, s * 1.3)), p + Vector3(0, 0.6 * s, 0)))
		_collider(body, "Bush%d" % idx, Vector3(1.8 * s, 1.3 * s, 1.8 * s), p + Vector3(0, 0.65 * s, 0))
		idx += 1
	# Fade distances per graphics preset (EnvironmentQuality, M12).
	_multimesh(g, "Trunks", trunk_mesh, mats["bark"], trunk_xf, "vegetation")
	_multimesh(g, "Canopies", canopy_mesh, mats["leaves"], canopy_xf, "vegetation")
	_multimesh(g, "Bushes", bush_mesh, mats["leaves"], bush_xf, "vegetation_small")


func _kept(points: Array[Vector3]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p in points:
		if _free_spot(p):
			out.append(p)
	return out


func _free_spot(p: Vector3) -> bool:
	if absf(p.x) < 6.0:  # main road
		return false
	if p.z > -44.0 and p.z < -36.0 and p.x > 0.0 and p.x < 120.0:  # farm road
		return false
	for z: Array in _clear_zones:
		if Vector2(p.x - z[0].x, p.z - z[0].z).length() < z[1]:
			return false
	return true


func _collider(body: StaticBody3D, name: String, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.name = name
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	body.add_child(cs)
	cs.owner = scene_root
	var m := BoxMesh.new()
	m.size = size
	nav_sources.append([cs, m])


## Size (m) of the vegetation chunks: each is one MultiMeshInstance3D, so
## frustum culling and the preset fade distance work per chunk (M12).
const CHUNK := 64.0


## Instances grouped by chunk under a node [param name]; every chunk joins
## [param fade_group] (see EnvironmentQuality).
func _multimesh(parent: Node3D, name: String, mesh: Mesh, mat: Material, xforms: Array[Transform3D], fade_group: String) -> void:
	var holder := Node3D.new()
	holder.name = name
	_own(holder, parent)
	var cells := {}
	for xf in xforms:
		var key := Vector2i(floori(xf.origin.x / CHUNK), floori(xf.origin.z / CHUNK))
		if not cells.has(key):
			cells[key] = [] as Array[Transform3D]
		(cells[key] as Array[Transform3D]).append(xf)
	var keys := cells.keys()
	keys.sort()
	for key: Vector2i in keys:
		var list: Array[Transform3D] = cells[key]
		var centre := Vector3((key.x + 0.5) * CHUNK, 0, (key.y + 0.5) * CHUNK)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i].translated(-centre))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%d_%d" % [name, key.x, key.y]
		mmi.position = centre
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_own(mmi, holder)
		mmi.add_to_group(fade_group, true)


# --- People ------------------------------------------------------------------------

func _enemies() -> void:
	# 12 Dorrak militia: village (checkpoint + streets), farm, watchtower, north road.
	var village := group("Village")
	var loop := markers("VillageLoop", [Vector3(-6, 0, -36), Vector3(-6, 0, 30), Vector3(6, 0, 30), Vector3(6, 0, -36)], village)
	var square := markers("SquareRoute", [Vector3(-8, 0, -14), Vector3(8, 0, 14), Vector3(-9, 0, 18)], village)
	npc("CheckpointVeteran", "dorrak_militia_veteran", Vector3(-2, 0, -47), village)
	npc("CheckpointRifleman", "dorrak_militia_rifleman", Vector3(4, 0, -47), village)
	npc("StreetPatrol", "dorrak_militia_recruit", Vector3(-6, 0, -36), village, {"patrol_route": loop})
	npc("SquarePatrol", "dorrak_militia_rifleman", Vector3(-8, 0, -14), village, {"patrol_route": square})
	npc("HouseGuard", "dorrak_militia_recruit", Vector3(16, 0, -24), village)
	# Seeded variation (M9): the marksman uses the west or the east house.
	var post := variant_set("MarksmanPost", village)
	npc("WindowMarksman", "dorrak_militia_marksman", Vector3(-15, 0, 1), post.get_child(0))
	npc("WindowMarksman", "dorrak_militia_marksman", Vector3(15, 0, 1), post.get_child(1))

	var farm := group("Farm")
	var farm_route := markers("FarmRoute", [Vector3(96, 0, -58), Vector3(144, 0, -58), Vector3(144, 0, -12), Vector3(96, 0, -20)], farm)
	npc("BarnVeteran", "dorrak_militia_veteran", Vector3(118, 0, -40), farm)
	var farm_road := markers("FarmRoadRoute", [Vector3(98, 0, -40), Vector3(30, 0, -40)], farm)
	var rounds := variant_set("FarmPatrolRoute", farm)
	npc("FarmPatrol", "dorrak_militia_rifleman", Vector3(96, 0, -58), rounds.get_child(0), {"patrol_route": farm_route})
	npc("FarmPatrol", "dorrak_militia_rifleman", Vector3(98, 0, -40), rounds.get_child(1), {"patrol_route": farm_road})
	npc("FarmhouseGuard", "dorrak_militia_recruit", Vector3(114, 0, -26), farm)

	# The tower crew is either up the tower or manning a road block north.
	var tower := variant_set("Tower", group("TowerCrew"))
	npc("TowerMarksman", "dorrak_militia_marksman", Vector3(-90, 7.5, -110), tower.get_child(0))
	npc("TowerRifleman", "dorrak_militia_rifleman", Vector3(-86, 2.5, -104), tower.get_child(0))
	npc("TowerMarksman", "dorrak_militia_marksman", Vector3(-4, 0, -120), tower.get_child(1))
	npc("TowerRifleman", "dorrak_militia_rifleman", Vector3(4, 0, -122), tower.get_child(1))

	var north := group("NorthRoad")
	npc("RoadSentry", "dorrak_militia_rifleman", Vector3(3, 0, -150), north)


## Node in group "variant_set" with children A, B: the mission keeps one.
func variant_set(name: String, parent: Node3D) -> Node3D:
	var s := Node3D.new()
	s.name = name
	_own(s, parent)
	s.add_to_group("variant_set", true)
	for n in ["A", "B"]:
		var o := Node3D.new()
		o.name = n
		_own(o, s)
	return s


func _civilians() -> void:
	var g := group("Civilians")
	var r1 := markers("RouteVaro", [Vector3(-10, 0, 8), Vector3(-10, 0, 22), Vector3(10, 0, 20)], g)
	var r2 := markers("RouteDuskan", [Vector3(10, 0, -8), Vector3(-4, 0, -10)], g)
	var r3 := markers("RouteKovar", [Vector3(104, 0, 0), Vector3(132, 0, 2)], g)
	npc("Varo", "civilian_varo", Vector3(-10, 0, 8), g, {"patrol_route": r1})
	npc("Duskan", "civilian_duskan", Vector3(10, 0, -8), g, {"patrol_route": r2})
	npc("Halim", "civilian_halim", Vector3(-15, 0, 26), g)
	npc("Kovar", "civilian_kovar", Vector3(104, 0, 0), g, {"patrol_route": r3})
	npc("Senn", "civilian_senn", Vector3(112, 0, -22), g)
	# Refuges: inside houses.
	var refuges := [Vector3(-16, 0, 25), Vector3(16, 0, 25), Vector3(-16, 0, 0), Vector3(16, 0, 0), Vector3(116, 0, -24)]
	var i := 0
	for p: Vector3 in refuges:
		var m := Marker3D.new()
		m.name = "Refuge%d" % i
		m.position = p
		_own(m, g)
		m.add_to_group("refuge", true)
		i += 1


func _anchors() -> void:
	var g := group("Anchors")
	var points := {
		"Insertion": Vector3(0, 0, 170),
		"Overlook": Vector3(-30, 3.0, 66),
		"RadioSet": Vector3(16, 0.8, -26.5),
		"BarnSearch": Vector3(120, 0, -40),
		"QrfRally": Vector3(0, 0, -20),
		"Extraction": Vector3(90, 0, 150),
	}
	for n: String in points:
		var m := Marker3D.new()
		m.name = n
		m.position = points[n]
		_own(m, g)
	markers("WanderSpawn", [Vector3(-150, 0, 20), Vector3(-152, 0, 24), Vector3(-148, 0, 25)], g)
	var rally := Marker3D.new()
	rally.name = "WanderRally"
	rally.position = Vector3(-30, 0, 10)
	_own(rally, g)
	markers("QrfSpawn", [Vector3(-8, 0, -185), Vector3(0, 0, -186), Vector3(8, 0, -185), Vector3(4, 0, -180)], g)
	box("LzPole", Vector3(0.15, 3.0, 0.15), Vector3(90, 1.5, 150), "accent")
	label3d("ZONA DE EXTRACCIÓN", Vector3(90, 3.6, 150))
	for n: String in ["MissionManager", "MissionScreens"]:
		var node := (CanvasLayer.new() if n == "MissionScreens" else Node.new()) as Node
		node.name = n
		node.set_script(load("res://scripts/mission/mission_manager.gd" if n == "MissionManager" else "res://scripts/ui/mission_screens.gd"))
		_own(node)


func _player_and_squad() -> void:
	var spawn := Marker3D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = Vector3(0, 0.05, 170)
	_own(spawn)
	var player: Node3D = load("res://scenes/player/player.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = spawn.position
	scene_root.add_child(player)
	player.owner = scene_root
	var team := [["Ivek", "horizon_ivek", Vector3(-3, 0, 173)], ["Ferreira", "horizon_ferreira", Vector3(3, 0, 173)],
		["Okafor", "horizon_okafor", Vector3(0, 0, 176)]]
	for t: Array in team:
		npc(t[0], t[1], t[2], null, {"squad_member": true})
	for p in ["res://scenes/ui/hud.tscn", "res://scenes/ui/pause_menu.tscn"]:
		var n: Node = load(p).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		scene_root.add_child(n)
		n.owner = scene_root


func _benchmark() -> void:
	var g := markers("BenchmarkPath", [
		Vector3(0, 1.7, 170), Vector3(-30, 4.7, 70), Vector3(0, 1.7, 30), Vector3(0, 1.7, -40),
		Vector3(-90, 9.0, -100), Vector3(-120, 1.7, 0), Vector3(-80, 1.7, 100), Vector3(60, 1.7, 40),
		Vector3(120, 1.7, -10), Vector3(90, 1.7, 150), Vector3(0, 1.7, 170),
	])
	var auto := Node.new()
	auto.name = "DevAutomation"
	auto.set_script(load("res://scripts/core/dev_automation.gd"))
	_own(auto)
	auto.set("path_root", g)
