class_name Breakable
extends RigidBody3D
## A loose prop: it rests frozen (as cheap as a static body) until a bullet pushes it or
## whatever held it up breaks; then it falls and tumbles. With finite [member hit_points]
## it also breaks: the model is replaced by physical fragments wearing the prop's own
## material, with a dust/splinter burst. The model (a sibling in the generated scene)
## is moved under this body at start so both move together.

signal broken

const SFX := preload("res://assets/audio/sfx/impact_hard.wav")
const MAX_DEBRIS := 160
## Per kind: [dust look (ImpactEffects.LOOK), fragment count, density kg/m³ of the bounding box].
const KIND_LOOK := {
	"wood": ["wood", 9, 110.0],
	"ceramic": ["concrete", 10, 260.0],
	"glass": ["glass", 10, 200.0],
	"plastic": ["concrete", 7, 45.0],
	"cardboard": ["wood", 6, 35.0],
	"metal_light": ["metal", 5, 120.0],
	"metal": ["metal", 5, 160.0],
}
## Push given to a prop per point of bullet damage (N·s); exaggerated a little so it reads.
const PUSH_PER_DAMAGE := 0.07

@export var model: NodePath
## wood, ceramic, glass, plastic, cardboard, metal_light or metal.
@export var kind := "wood"
## Damage it takes before breaking (a rifle round does ~35–55). INF: it only moves.
@export var hit_points := 30.0

var is_broken := false
var _shape: CollisionShape3D


func _ready() -> void:
	set_meta("material", {"glass": "glass", "metal_light": "thin_metal", "metal": "metal"}.get(kind, "wood"))
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	for c in get_children():
		if c is CollisionShape3D:
			_shape = c
	if _shape and _shape.shape is BoxShape3D:
		var size := (_shape.shape as BoxShape3D).size
		var look: Array = KIND_LOOK.get(kind, KIND_LOOK["wood"])
		mass = clampf(size.x * size.y * size.z * float(look[2]), 0.4, 90.0)
		center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		center_of_mass = _shape.position
	_adopt_model.call_deferred()


## Moves the model under this body (keeping where it is) so it follows the physics.
func _adopt_model() -> void:
	var visual := get_node_or_null(model) as Node3D
	if visual and visual.get_parent() != self:
		visual.reparent(self)
		model = get_path_to(visual)


## Called by the shooter's ballistics for each hit (see PlayerEquipment._fire_one).
func on_bullet_hit(hit: Dictionary) -> void:
	if is_broken:
		return
	var damage := float(hit.get("damage", 30.0))
	var at: Vector3 = hit.get("position", global_position)
	var dir := Vector3.ZERO
	if hit.has("source") and hit.source is Node3D:
		dir = (at - (hit.source as Node3D).global_position).normalized()
	hit_points -= damage
	if hit_points <= 0.0:
		shatter(at, dir)
		return
	loosen()
	if dir != Vector3.ZERO:
		apply_impulse(dir * damage * PUSH_PER_DAMAGE, at - global_transform * center_of_mass)


## Lets the prop fall and move from now on, and frees whatever rests on it.
func loosen() -> void:
	if not freeze or is_broken:
		return
	freeze = false
	sleeping = false
	_wake_above.call_deferred()


## Loosens the props resting on top of this one (they would float once it moves or breaks).
func _wake_above() -> void:
	if _shape == null or not (_shape.shape is BoxShape3D) or not is_inside_tree():
		return
	var size := (_shape.shape as BoxShape3D).size
	var probe := BoxShape3D.new()
	probe.size = Vector3(size.x + 0.1, 0.3, size.z + 0.1)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = probe
	q.transform = Transform3D(_shape.global_basis.orthonormalized(), _shape.global_position + Vector3.UP * (size.y * 0.5 + 0.1))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	for r: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 16):
		if r.collider is Breakable and r.collider != self:
			(r.collider as Breakable).loosen()


func shatter(at: Vector3, push_dir := Vector3.ZERO) -> void:
	if is_broken:
		return
	is_broken = true
	var visual := get_node_or_null(model) as Node3D
	var parent := get_parent()
	var look: Array = KIND_LOOK.get(kind, KIND_LOOK["wood"])
	var shape_center := _shape.global_position if _shape else global_position
	# Free what stood on it before this body leaves the physics world.
	_wake_above()
	if visual and visual.is_inside_tree():
		_spawn_fragments(visual, at, push_dir, int(look[1]))
	ImpactEffects.emit(parent, shape_center, Vector3.UP, ImpactEffects.PUFF,
		Color((ImpactEffects.LOOK.get(look[0], ImpactEffects.LOOK["concrete"]) as Array)[1], 0.7),
		14, Vector2(0.25, 0.55), Vector2(0.4, 1.6), 70.0, -0.2, 1.8)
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
		var size := Vector3(piece.x * randf_range(0.5, 1.0), piece.y * randf_range(0.35, 0.9), piece.z * randf_range(0.5, 1.0)).max(Vector3.ONE * 0.03)
		body.mass = maxf(mass / count, 0.05)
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
		# Pieces mostly collapse where the prop stood; the ones near the hit fly a little.
		var out := body.global_position - at
		var near := clampf(1.0 - out.length() / maxf(box.size.length(), 0.1), 0.0, 1.0)
		out.y = absf(out.y) * 0.5 + 0.15
		var velocity := out.normalized() * randf_range(0.3, 1.0) * (0.6 + near * 1.4) + push_dir * randf_range(0.3, 1.2) * near
		body.linear_velocity = velocity
		body.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 6.0
		_settle(body)
	while holder.get_child_count() > MAX_DEBRIS:
		holder.get_child(0).free()


## Freezes fragments once they rest so dozens of them cost nothing.
static func _settle(body: RigidBody3D) -> void:
	# A tween bound to the body dies with it, so nothing outlives a freed fragment or scene.
	body.create_tween().tween_callback(body.set.bind(&"freeze", true)).set_delay(8.0)
