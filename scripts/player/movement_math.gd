class_name MovementMath
extends RefCounted
## Stateless helpers for locomotion with inertia.


## Moves the horizontal part of [param current] towards [param target].
## Uses [param accel] when speeding up in a similar direction and
## [param decel] when stopping or reversing. Vertical velocity is preserved.
static func approach_horizontal(current: Vector3, target: Vector3, accel: float, decel: float, delta: float) -> Vector3:
	var cur := Vector2(current.x, current.z)
	var tgt := Vector2(target.x, target.z)
	var rate := accel
	if tgt.length_squared() < 0.0001 or cur.dot(tgt) < 0.0 or tgt.length() < cur.length():
		rate = decel
	var next := cur.move_toward(tgt, rate * delta)
	return Vector3(next.x, current.y, next.y)


static func horizontal_speed(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()
