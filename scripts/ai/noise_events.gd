class_name NoiseEvents
extends RefCounted
## Delivers sounds and near misses to the NPCs of the emitter's scene tree.
## Not a global event bus: callers pass the emitting node and only NPCs in
## range react, each with its own hearing ([PerceptionConfig]).


static func footstep(source: Node3D, position: Vector3, loudness: float) -> void:
	_emit(source, position, loudness, false)


static func gunshot(source: Node3D, loudness := 1.0) -> void:
	_emit(source, source.global_position, loudness, true)


## A bullet travelled from [param from] to [param to]: NPCs close to the line
## are suppressed.
static func bullet(source: Node3D, from: Vector3, to: Vector3) -> void:
	if not source.is_inside_tree():
		return
	for n in source.get_tree().get_nodes_in_group("npc"):
		var npc := n as NpcAgent
		if npc == source or npc.is_dead:
			continue
		var chest := npc.global_position + Vector3.UP * 1.2
		var closest := Geometry3D.get_closest_point_to_segment(chest, from, to)
		if closest.distance_to(chest) <= npc.perception.near_miss_radius:
			npc.on_near_miss(source, closest)


static func _emit(source: Node3D, position: Vector3, loudness: float, is_gunshot: bool) -> void:
	if not source.is_inside_tree():
		return
	for n in source.get_tree().get_nodes_in_group("npc"):
		var npc := n as NpcAgent
		if npc != source:
			npc.hear(source, position, loudness, is_gunshot)
