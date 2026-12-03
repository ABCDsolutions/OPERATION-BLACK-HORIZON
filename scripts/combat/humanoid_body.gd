class_name HumanoidBody
extends Node3D
## Greybox humanoid made of hit zones (head, torso, arms, legs) bound to a
## HealthComponent. Shared by practice dummies and NPCs. Supports a crouched
## pose by lowering the upper zones.

const Z := HealthComponent.Zone
## [zone, shape ("box"/"sphere"), size, standing position]
const PARTS := [
	[Z.LEGS, "box", Vector3(0.36, 0.86, 0.2), Vector3(0, 0.43, 0)],
	[Z.TORSO, "box", Vector3(0.44, 0.6, 0.24), Vector3(0, 1.16, 0)],
	[Z.ARMS, "box", Vector3(0.1, 0.62, 0.12), Vector3(-0.29, 1.12, 0)],
	[Z.ARMS, "box", Vector3(0.1, 0.62, 0.12), Vector3(0.29, 1.12, 0)],
	[Z.HEAD, "sphere", Vector3(0.22, 0.22, 0.22), Vector3(0, 1.62, 0)],
]
const CROUCH_DROP := 0.55

var zones: Array[HitZone] = []
var zone_layer := 1 | 4
var _base_y: Array[float] = []
var _crouch := 0.0


## [param gear]: helmet, chest rig and pack (soldiers); without it, a bare
## head (civilians, dummies). Gear is visual only: no extra hit zones.
func build(health: HealthComponent, color: Color, layer: int = 1 | 4, gear := false) -> void:
	zone_layer = layer
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	var head_mat := mat.duplicate() as StandardMaterial3D
	head_mat.albedo_color = color.darkened(0.15)
	for p: Array in PARTS:
		var zone: int = p[0]
		var size: Vector3 = p[2]
		var body := HitZone.new()
		body.name = "%s%d" % [String(HealthComponent.ZONE_NAMES[zone]).capitalize(), zones.size()]
		body.zone = zone
		body.health = health
		body.collision_layer = layer
		body.collision_mask = 0
		body.position = p[3]
		var cs := CollisionShape3D.new()
		var mi := MeshInstance3D.new()
		if p[1] == "sphere":
			var s := SphereShape3D.new()
			s.radius = size.x * 0.5
			cs.shape = s
			var m := SphereMesh.new()
			m.radius = size.x * 0.5
			m.height = size.x
			mi.mesh = m
		else:
			var b := BoxShape3D.new()
			b.size = size
			cs.shape = b
			var m := BoxMesh.new()
			m.size = size
			mi.mesh = m
		mi.material_override = head_mat if zone == Z.HEAD else mat
		body.add_child(cs)
		body.add_child(mi)
		add_child(body)
		zones.append(body)
		_base_y.append(body.position.y)
		if gear:
			_add_gear(body, zone, color)


func _add_gear(zone_body: Node3D, zone: int, color: Color) -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = color.darkened(0.35)
	dark.roughness = 0.8
	if zone == Z.HEAD:
		var helmet := MeshInstance3D.new()
		helmet.name = "Helmet"
		var m := SphereMesh.new()
		m.radius = 0.135
		m.height = 0.17
		helmet.mesh = m
		helmet.position = Vector3(0, 0.05, 0)
		helmet.material_override = dark
		zone_body.add_child(helmet)
	elif zone == Z.TORSO:
		for part: Array in [["Rig", Vector3(0.4, 0.3, 0.08), Vector3(0, 0.02, -0.15)],
				["Pack", Vector3(0.32, 0.42, 0.16), Vector3(0, 0.05, 0.19)]]:
			var mi := MeshInstance3D.new()
			mi.name = part[0]
			var b := BoxMesh.new()
			b.size = part[1]
			mi.mesh = b
			mi.position = part[2]
			mi.material_override = dark
			zone_body.add_child(mi)


## 0 = standing, 1 = crouched. Legs stay; the rest drops.
func set_crouch(amount: float) -> void:
	_crouch = clampf(amount, 0.0, 1.0)
	for i in zones.size():
		if zones[i].zone == Z.LEGS:
			continue
		zones[i].position.y = _base_y[i] - CROUCH_DROP * _crouch


## Hides the greybox meshes when a rigged model represents the character.
func set_meshes_visible(value: bool) -> void:
	for z in zones:
		for c in z.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).visible = value


func set_zones_enabled(enabled: bool) -> void:
	for z in zones:
		z.collision_layer = zone_layer if enabled else 0


func zone_rids() -> Array[RID]:
	var out: Array[RID] = []
	for z in zones:
		out.append(z.get_rid())
	return out
