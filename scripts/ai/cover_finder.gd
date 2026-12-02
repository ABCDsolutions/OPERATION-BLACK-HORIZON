class_name CoverFinder
extends RefCounted
## Finds a nearby spot where a crouched NPC is hidden from a threat position.
## Samples rings around the NPC; a spot counts as cover when the line from a
## crouched head (0.9 m) to the threat's eyes is blocked by world geometry.

const RINGS := [3.0, 6.0, 9.0, 13.0]
const SAMPLES_PER_RING := 12
const WORLD_MASK := 1
const CROUCH_EYE := 0.9


static func is_covered(space: PhysicsDirectSpaceState3D, spot: Vector3, threat: Vector3, exclude: Array[RID] = []) -> bool:
	var q := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * CROUCH_EYE, threat + Vector3.UP * 1.5, WORLD_MASK, exclude)
	return not space.intersect_ray(q).is_empty()


## Returns the best cover spot, or Vector3.INF if none was found.
static func find(space: PhysicsDirectSpaceState3D, from: Vector3, threat: Vector3, exclude: Array[RID] = []) -> Vector3:
	var best := Vector3.INF
	var best_cost := INF
	var to_threat := (threat - from)
	to_threat.y = 0.0
	var threat_dist := to_threat.length()
	for r: float in RINGS:
		for i in SAMPLES_PER_RING:
			var a := TAU * float(i) / SAMPLES_PER_RING
			var cand := from + Vector3(cos(a), 0.0, sin(a)) * r
			# Drop to the ground.
			var down := PhysicsRayQueryParameters3D.create(cand + Vector3.UP * 2.0, cand + Vector3.DOWN * 3.0, WORLD_MASK, exclude)
			var g := space.intersect_ray(down)
			if g.is_empty() or (g.normal as Vector3).y < 0.7:
				continue
			cand = g.position
			if absf(cand.y - from.y) > 1.2:
				continue
			# Must be free for a standing body.
			if not _is_free(space, cand, exclude):
				continue
			if not is_covered(space, cand, threat, exclude):
				continue
			# Reachable in a straight line (no navmesh until M4).
			var path := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.5, cand + Vector3.UP * 0.5, WORLD_MASK, exclude)
			if not space.intersect_ray(path).is_empty():
				continue
			var closer := threat_dist - Vector2(threat.x - cand.x, threat.z - cand.z).length()
			var cost := r + maxf(closer, 0.0) * 1.5
			if cost < best_cost:
				best_cost = cost
				best = cand
		if best != Vector3.INF:
			break
	return best


static func _is_free(space: PhysicsDirectSpaceState3D, spot: Vector3, exclude: Array[RID]) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.6
	var p := PhysicsShapeQueryParameters3D.new()
	p.shape = shape
	p.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.9)
	p.collision_mask = WORLD_MASK
	p.exclude = exclude
	return space.intersect_shape(p, 1).is_empty()
