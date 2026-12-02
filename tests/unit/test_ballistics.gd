extends TestCase

const AR := preload("res://resources/weapons/ar_k7_kestrel.tres")


func test_drop_without_drag_matches_physics() -> void:
	var r := Ballistics.simulate(Vector3.ZERO, Vector3(0, 0, -800), 0.0, 0.5)
	var pos: Vector3 = r[0]
	assert_almost(pos.z, -400.0, 0.01)
	# Explicit Euler drops slightly less than 0.5*g*t^2; within 2%.
	assert_almost(-pos.y, 0.5 * Ballistics.GRAVITY * 0.25, 0.03)


func test_drag_slows_round() -> void:
	var r := Ballistics.simulate(Vector3.ZERO, Vector3(0, 0, -880), AR.drag, 0.5)
	var vel: Vector3 = r[1]
	assert_lt(vel.length(), 880.0)
	assert_gt(vel.length(), 700.0)


func test_damage_falloff_and_floor() -> void:
	assert_almost(Ballistics.damage_at_speed(AR, AR.muzzle_velocity), AR.damage)
	assert_lt(Ballistics.damage_at_speed(AR, AR.muzzle_velocity * 0.9), AR.damage)
	assert_almost(Ballistics.damage_at_speed(AR, 10.0), AR.damage * AR.min_damage_fraction)


func test_spread_stays_inside_cone() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var fwd := Vector3(0.3, 0.1, -1).normalized()
	var max_seen := 0.0
	for i in 500:
		var d := Ballistics.spread_direction(fwd, 2.0, rng)
		max_seen = maxf(max_seen, rad_to_deg(fwd.angle_to(d)))
	assert_true(max_seen <= 2.0001, "max %.4f" % max_seen)
	assert_gt(max_seen, 1.5, "uses the cone")
	assert_true(Ballistics.spread_direction(fwd, 0.0, rng).is_equal_approx(fwd))


func test_material_lookup() -> void:
	var n := Node.new()
	assert_eq(Ballistics.material_of(n), "concrete")
	n.set_meta("material", "wood")
	assert_eq(Ballistics.material_of(n), "wood")
	n.free()
