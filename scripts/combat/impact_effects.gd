class_name ImpactEffects
extends RefCounted
## Bullet holes and impact sounds. Keeps at most MAX_MARKS marks per scene.

const MAX_MARKS := 96
const HARD := preload("res://assets/audio/sfx/impact_hard.wav")
const FLESH := preload("res://assets/audio/sfx/impact_flesh.wav")

static var _mark_mesh: QuadMesh
static var _mark_mat: StandardMaterial3D


static func spawn(parent: Node, position: Vector3, normal: Vector3, material: String) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var holder := parent.get_node_or_null("ImpactMarks")
	if holder == null:
		holder = Node3D.new()
		holder.name = "ImpactMarks"
		parent.add_child(holder)
	if material != "flesh":
		if _mark_mesh == null:
			_mark_mesh = QuadMesh.new()
			_mark_mesh.size = Vector2(0.05, 0.05)
			_mark_mat = StandardMaterial3D.new()
			_mark_mat.albedo_color = Color(0.05, 0.05, 0.05)
			_mark_mat.roughness = 1.0
		var mark := MeshInstance3D.new()
		mark.mesh = _mark_mesh
		mark.material_override = _mark_mat
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mark)
		var up := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
		mark.global_transform = Transform3D(Basis.looking_at(-normal, up), position + normal * 0.003)
		while holder.get_child_count() > MAX_MARKS:
			var old := holder.get_child(0)
			holder.remove_child(old)
			old.queue_free()
	var sound := AudioStreamPlayer3D.new()
	sound.stream = FLESH if material == "flesh" else HARD
	sound.pitch_scale = randf_range(0.85, 1.15)
	sound.volume_db = -6.0
	sound.unit_size = 6.0
	sound.bus = &"SFX"
	sound.finished.connect(sound.queue_free)
	sound.tree_exiting.connect(sound.stop)
	parent.add_child(sound)
	sound.global_position = position
	sound.play()
