class_name MissionObject
extends StaticBody3D
## Something the player must pick up or use for an INTERACT objective.
## Built by the MissionManager at an anchor; emits [signal used] once.

signal used(object: MissionObject)

var object_name := "objeto"


func setup(display_name: String) -> void:
	object_name = display_name
	collision_layer = 1 | 16
	var size := Vector3(0.5, 0.18, 0.36)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.55, 0.15)
	mesh.material_override = mat
	mesh.position.y = size.y * 0.5
	add_child(mesh)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size + Vector3(0.2, 0.3, 0.2)
	cs.shape = shape
	cs.position.y = size.y * 0.5
	add_child(cs)


func prompt(_user: Object) -> String:
	return "[F] Recoger %s" % object_name


func interact(_user: Object) -> void:
	used.emit(self)
	queue_free()
