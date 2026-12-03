class_name Breakable
extends StaticBody3D
## A prop that breaks when shot: the model is removed and replaced by physical
## fragments wearing the prop's own material, with a dust/splinter burst.
## Sits on the prop's collision body; [member model] is the visual it hides.

signal broken

const SFX := preload("res://assets/audio/sfx/impact_hard.wav")
const MAX_DEBRIS := 160
## Fragment colour hints per kind (dust, debris); the fragments use the model's material.
const KIND_LOOK := {
	"wood": ["wood", 7],
	"ceramic": ["concrete", 9],
	"glass": ["glass", 10],
	"plastic": ["concrete", 6],
	"cardboard": ["wood", 5],
	"metal_light": ["metal", 4],
}

@export var model: NodePath
## wood, ceramic, glass, plastic, cardboard or metal_light.
@export var kind := "wood"
## Damage it takes before breaking (a rifle round does ~35–55).
@export var hit_points := 30.0

var is_broken := false


func _ready() -> void:
	set_meta("material", "glass" if kind == "glass" else ("thin_metal" if kind == "metal_light" else "wood"))


## Called by the shooter's ballistics for each hit (see PlayerEquipment._fire_one).
func on_bullet_hit(hit: Dictionary) -> void:
	if is_broken:
		return
	hit_points -= float(hit.get("damage", 30.0))
	if hit_points <= 0.0:
		var dir := Vector3.ZERO
		if hit.has("source") and hit.source is Node3D:
			dir = (hit.position - (hit.source as Node3D).global_position).normalized()
		shatter(hit.get("position", global_position), dir)


func shatter(at: Vector3, push_dir := Vector3.ZERO) -> void:
	if is_broken:
		return
	is_broken = true
	var visual := get_node_or_null(model) as Node3D
	var parent := get_parent()
	var look: Array = KIND_LOOK.get(kind, KIND_LOOK["wood"])
	if visual and visual.is_inside_tree():
		_spawn_fragments(visual, at, push_dir, int(look[1]))
		visual.queue_free()
	var shape_center := global_position
	for c in get_children():
		if c is CollisionShape3D:
			shape_center = (c as CollisionShape3D).global_position
	ImpactEffects.emit(parent, shape_center, Vector3.UP, ImpactEffects.PUFF,
		Color((ImpactEffects.LOOK.get(look[0], ImpactEffects.LOOK["concrete"]) as Array)[1], 0.7),
		12, Vector2(0.2, 0.45), Vector2(0.5, 2.0), 70.0, -0.2, 1.6)
	var s := AudioStreamPlayer3D.new()
	s.stream = SFX
	s.pitch_scale = randf_range(0.55, 0.75) if kind in ["wood", "cardboard"] else randf_range(1.2, 1.6)
	s.volume_db = -1.0
	s.bus = &"SFX"
	s.finished.connect(s.queue_free)
	parent.add_child(s)
	s.global_position = shape_center
	s.play()
	broken.emit()
	queue_free()


func _spawn_fragments(visual: Node3D, at: Vector3, push_dir: Vector3, count: int) -> void:
	var meshes := visual.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty():
		return
	var src := meshes[0] as MeshInstance3D
	var mat: Material = src.get_active_material(0)
	var box := AABB()
	var first := true
	for m: MeshInstance3D in meshes:
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var holder := get_parent().get_node_or_null("Debris") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Debris"
		get_parent().add_child(holder)
	var piece := box.size / pow(float(count), 1.0 / 3.0)
	for i in count:
		var body := RigidBody3D.new()
		body.collision_layer = 0  # nothing collides with debris: no tripping, no bullet stops
		body.collision_mask = 1
		body.mass = 0.3
		var size := Vector3(piece.x * randf_range(0.4, 1.0), piece.y * randf_range(0.3, 0.9), piece.z * randf_range(0.4, 1.0)).max(Vector3.ONE * 0.025)
		var mi := MeshInstance3D.new()
		var mesh: PrimitiveMesh = BoxMesh.new() if i % 2 == 0 else PrismMesh.new()
		mesh.set("size", size)
		mi.mesh = mesh
		mi.material_override = mat
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		holder.add_child(body)
		body.global_position = box.position + Vector3(randf(), randf(), randf()) * box.size
		body.rotation = Vector3(randf(), randf(), randf()) * TAU
		var out := (body.global_position - at)
		out.y = absf(out.y) + 0.3
		var impulse := out.normalized() * randf_range(0.4, 1.4) + push_dir * randf_range(0.3, 1.0)
		body.apply_central_impulse(impulse * body.mass * 4.0)
		body.apply_torque_impulse(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.02)
		_settle(body)
	while holder.get_child_count() > MAX_DEBRIS:
		holder.get_child(0).free()


## Freezes fragments once they rest so dozens of them cost nothing.
static func _settle(body: RigidBody3D) -> void:
	# A tween bound to the body dies with it, so nothing outlives a freed fragment or scene.
	body.create_tween().tween_callback(body.set.bind(&"freeze", true)).set_delay(6.0)
