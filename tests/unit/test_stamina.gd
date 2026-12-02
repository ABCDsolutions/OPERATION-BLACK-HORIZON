extends TestCase

const S := MovementConfig.Stance


func test_sprint_drains() -> void:
	var s := StaminaModel.new()
	s.tick(1.0, true, true, S.STAND)
	assert_almost(s.current, 100.0 - s.sprint_drain_per_sec)


func test_exhaustion_blocks_sprint_until_threshold() -> void:
	var s := StaminaModel.new()
	var events := []
	s.exhausted.connect(func() -> void: events.append("ex"))
	s.recovered.connect(func() -> void: events.append("rec"))
	for i in 20:
		s.tick(1.0, true, true, S.STAND)
	assert_true(s.is_exhausted)
	assert_false(s.can_sprint())
	assert_eq(events, ["ex"])
	# Rest: delay, then regenerate past the threshold.
	var t := 0.0
	while s.is_exhausted and t < 30.0:
		s.tick(0.1, false, false, S.STAND)
		t += 0.1
	assert_false(s.is_exhausted)
	assert_true(s.can_sprint())
	assert_true(s.current >= s.recovery_threshold)
	var expected := s.regen_delay + s.recovery_threshold / s.regen_per_sec
	assert_almost(t, expected, 0.25, "recovery time")
	assert_eq(events, ["ex", "rec"])


func test_regen_waits_for_delay() -> void:
	var s := StaminaModel.new()
	s.consume(50.0)
	s.tick(s.regen_delay * 0.5, false, false, S.STAND)
	assert_almost(s.current, 50.0)


func test_prone_regenerates_faster() -> void:
	var a := StaminaModel.new()
	var b := StaminaModel.new()
	a.consume(60.0)
	b.consume(60.0)
	for i in 50:
		a.tick(0.1, false, false, S.STAND)
		b.tick(0.1, false, false, S.PRONE)
	assert_gt(b.current, a.current)


func test_moving_regenerates_slower() -> void:
	var a := StaminaModel.new()
	var b := StaminaModel.new()
	a.consume(60.0)
	b.consume(60.0)
	for i in 50:
		a.tick(0.1, false, false, S.STAND)
		b.tick(0.1, false, true, S.STAND)
	assert_gt(a.current, b.current)


func test_jump_requires_stamina() -> void:
	var s := StaminaModel.new()
	assert_true(s.can_jump())
	s.consume(s.max_stamina - s.jump_cost * 0.25)
	assert_false(s.can_jump())


func test_drain_multiplier() -> void:
	var s := StaminaModel.new()
	s.tick(1.0, true, true, S.STAND, 1.5)
	assert_almost(s.current, 100.0 - s.sprint_drain_per_sec * 1.5)
