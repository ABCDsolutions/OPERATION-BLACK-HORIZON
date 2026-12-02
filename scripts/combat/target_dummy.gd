class_name TargetDummy
extends Node3D
## Humanoid practice target with head/torso/arm/leg hit zones. Falls when
## "killed" and stands back up after [member reset_time].

signal hit_registered(zone: int, damage: float)
signal knocked_down

@export var reset_time := 4.0
@export var color := Color(0.72, 0.66, 0.5)

var health: HealthComponent
var hits := 0
var _pivot: Node3D
var _zones: Array[HitZone] = []


func _ready() -> void:
	health = HealthComponent.new()
	health.name = "HealthComponent"
	add_child(health)
	health.damaged.connect(func(amount: float, zone: int) -> void:
		hits += 1
		hit_registered.emit(zone, amount))
	health.died.connect(_on_died)
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	var head_mat := mat.duplicate() as StandardMaterial3D
	head_mat.albedo_color = color.darkened(0.15)
	var Z := HealthComponent.Zone
	_zone(Z.LEGS, BoxShape3D, Vector3(0.36, 0.86, 0.2), Vector3(0, 0.43, 0), mat)
	_zone(Z.TORSO, BoxShape3D, Vector3(0.44, 0.6, 0.24), Vector3(0, 1.16, 0), mat)
	_zone(Z.ARMS, BoxShape3D, Vector3(0.1, 0.62, 0.12), Vector3(-0.29, 1.12, 0), mat)
	_zone(Z.ARMS, BoxShape3D, Vector3(0.1, 0.62, 0.12), Vector3(0.29, 1.12, 0), mat)
	_zone(Z.HEAD, SphereShape3D, Vector3(0.22, 0.22, 0.22), Vector3(0, 1.62, 0), head_mat)


func _zone(zone: int, shape_type: Variant, size: Vector3, pos: Vector3, mat: Material) -> void:
	var body := HitZone.new()
	body.name = HealthComponent.ZONE_NAMES[zone].capitalize() + str(_zones.size())
	body.zone = zone
	body.health = health
	body.collision_layer = 1 | 4
	body.collision_mask = 0
	body.position = pos
	var cs := CollisionShape3D.new()
	var mi := MeshInstance3D.new()
	if shape_type == SphereShape3D:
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
	mi.material_override = mat
	body.add_child(cs)
	body.add_child(mi)
	_pivot.add_child(body)
	_zones.append(body)


func is_down() -> bool:
	return health.is_dead


func _on_died() -> void:
	knocked_down.emit()
	for z in _zones:
		z.collision_layer = 0
	var tw := create_tween()
	tw.tween_property(_pivot, "rotation_degrees:x", -85.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(reset_time)
	tw.tween_property(_pivot, "rotation_degrees:x", 0.0, 0.6)
	tw.tween_callback(_stand_up)


func _stand_up() -> void:
	health.reset()
	for z in _zones:
		z.collision_layer = 1 | 4
