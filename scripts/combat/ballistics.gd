class_name Ballistics
extends RefCounted
## Bullet flight resolved instantly as a chain of ray segments: the round
## drops and slows over distance and can punch through thin materials.
## Kept free of game rules so it can be unit-tested.

const GRAVITY := 9.81
const STEP := 1.0 / 120.0
const MAX_PENETRATIONS := 3

## Penetration cost per metre of material (a rifle round has ~1.0 power,
## so it passes 5 cm of wood but not 25 cm of concrete). Bodies declare their material with
## set_meta("material", "wood"). Unknown/absent = concrete.
const MATERIAL_RESISTANCE := {
	"wood": 6.0,
	"thin_metal": 40.0,
	"glass": 2.0,
	"concrete": 60.0,
	"metal": 120.0,
	"earth": 80.0,
}


## Position and velocity after [param t] seconds of flight (Euler, same
## integrator as [method trace]).
static func simulate(origin: Vector3, velocity: Vector3, drag: float, t: float) -> Array:
	var pos := origin
	var vel := velocity
	var elapsed := 0.0
	while elapsed + STEP <= t + 0.000001:
		pos += vel * STEP
		vel = _advance_velocity(vel, drag, STEP)
		elapsed += STEP
	return [pos, vel]


static func _advance_velocity(vel: Vector3, drag: float, dt: float) -> Vector3:
	vel *= maxf(1.0 - drag * dt, 0.0)
	vel.y -= GRAVITY * dt
	return vel


static func material_of(collider: Object) -> String:
	if collider and collider.has_meta("material"):
		return collider.get_meta("material")
	return "concrete"


static func damage_at_speed(data: WeaponData, speed: float) -> float:
	var ratio := clampf(speed / data.muzzle_velocity, 0.0, 1.0)
	return data.damage * maxf(ratio * ratio, data.min_damage_fraction)


## Traces a shot. Returns an Array of hit Dictionaries in order:
## {collider, position, normal, distance, speed, damage, material, penetrated}.
## Stops at the first non-penetrable surface or at a HitZone (flesh).
static func trace(space: PhysicsDirectSpaceState3D, origin: Vector3, direction: Vector3, data: WeaponData, mask: int, exclude: Array[RID] = []) -> Array:
	var hits: Array = []
	var pos := origin
	var vel := direction.normalized() * data.muzzle_velocity
	var travelled := 0.0
	var power := data.penetration
	var penetrations := 0
	while travelled < data.max_range:
		var next := pos + vel * STEP
		var q := PhysicsRayQueryParameters3D.create(pos, next, mask, exclude)
		q.collide_with_areas = false
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			travelled += pos.distance_to(next)
			pos = next
			vel = _advance_velocity(vel, data.drag, STEP)
			if vel.length() < 50.0:
				break
			continue
		var hit_pos: Vector3 = hit.position
		travelled += pos.distance_to(hit_pos)
		var speed := vel.length()
		var collider: Object = hit.collider
		var material := "flesh" if collider is HitZone else material_of(collider)
		var record := {
			"collider": collider, "position": hit_pos, "normal": hit.normal,
			"distance": travelled, "speed": speed, "damage": damage_at_speed(data, speed),
			"material": material, "penetrated": false,
		}
		hits.append(record)
		if material == "flesh" or penetrations >= MAX_PENETRATIONS:
			break
		# Find the exit point by casting back from beyond the surface.
		var dir := vel.normalized()
		var probe_len := 0.6
		var back := PhysicsRayQueryParameters3D.create(hit_pos + dir * probe_len, hit_pos + dir * 0.001, mask, exclude)
		var exit := space.intersect_ray(back)
		if exit.is_empty() or exit.collider != collider:
			break
		var thickness := hit_pos.distance_to(exit.position)
		var cost := thickness * float(MATERIAL_RESISTANCE.get(material, 60.0))
		if cost >= power:
			break
		power -= cost
		record["penetrated"] = true
		penetrations += 1
		pos = exit.position + dir * 0.01
		vel = dir * vel.length() * (power / (power + cost))
	return hits


## Random direction inside a cone of [param half_angle_deg] around [param forward].
static func spread_direction(forward: Vector3, half_angle_deg: float, rng: RandomNumberGenerator) -> Vector3:
	if half_angle_deg <= 0.0:
		return forward.normalized()
	var f := forward.normalized()
	var up := Vector3.UP if absf(f.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var right := f.cross(up).normalized()
	var real_up := right.cross(f).normalized()
	# Uniform over the disc of the cone's cross-section.
	var r := tan(deg_to_rad(half_angle_deg)) * sqrt(rng.randf())
	var a := rng.randf() * TAU
	return (f + right * cos(a) * r + real_up * sin(a) * r).normalized()
