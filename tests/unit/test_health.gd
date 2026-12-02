extends TestCase

const Z := HealthComponent.Zone


func _hc() -> HealthComponent:
	var h := HealthComponent.new()
	h.health = h.max_health
	return h


func test_zone_multipliers() -> void:
	var h := _hc()
	assert_almost(h.apply_damage(10.0, Z.TORSO), 10.0)
	assert_almost(h.apply_damage(10.0, Z.LEGS), 7.0)
	assert_almost(h.apply_damage(10.0, Z.ARMS), 6.0)
	assert_almost(h.health, 77.0)
	h.free()


func test_rifle_headshot_is_lethal() -> void:
	var h := _hc()
	var died := []
	h.died.connect(func() -> void: died.append(1))
	h.apply_damage(34.0, Z.HEAD)
	assert_true(h.is_dead)
	assert_eq(died.size(), 1)
	h.apply_damage(34.0, Z.HEAD)
	assert_eq(died.size(), 1, "dies once")
	h.free()


func test_two_torso_hits_do_not_kill() -> void:
	var h := _hc()
	h.apply_damage(34.0, Z.TORSO)
	h.apply_damage(34.0, Z.TORSO)
	assert_false(h.is_dead)
	h.free()


func test_bleeding_starts_over_threshold_and_kills() -> void:
	var h := _hc()
	h.apply_damage(8.0, Z.TORSO)
	assert_false(h.is_bleeding(), "graze does not bleed")
	h.apply_damage(34.0, Z.TORSO)
	assert_true(h.is_bleeding())
	var t := 0.0
	while not h.is_dead and t < 300.0:
		h.tick(0.5)
		t += 0.5
	assert_true(h.is_dead, "untreated bleeding is fatal")
	h.free()


func test_bandage_stops_bleeding() -> void:
	var h := _hc()
	h.apply_damage(30.0, Z.TORSO)
	h.bandage()
	assert_false(h.is_bleeding())
	var hp := h.health
	h.tick(10.0)
	assert_almost(h.health, hp)
	h.free()


func test_leg_injury_slows() -> void:
	var h := _hc()
	assert_almost(h.leg_speed_multiplier(), 1.0)
	h.apply_damage(40.0, Z.LEGS)
	assert_lt(h.leg_speed_multiplier(), 1.0)
	assert_true(h.leg_speed_multiplier() >= 0.6)
	h.apply_damage(30.0, Z.ARMS)
	assert_gt(h.arm_sway_multiplier(), 1.0)
	h.free()


func test_fall_damage() -> void:
	var h := _hc()
	assert_almost(h.apply_fall(6.5), 0.0, 0.0001, "short fall")
	var dealt := h.apply_fall(10.0)
	assert_almost(dealt, 36.0, 0.01, "(10-7)*12 to legs")
	assert_gt(h.injury[Z.LEGS], 0.5)
	h.free()


func test_reset() -> void:
	var h := _hc()
	h.apply_damage(500.0)
	h.reset()
	assert_false(h.is_dead)
	assert_almost(h.health, h.max_health)
	h.free()
