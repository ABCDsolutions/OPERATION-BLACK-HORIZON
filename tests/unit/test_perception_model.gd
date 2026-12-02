extends TestCase
## Pure maths of NPC senses (PerceptionConfig): no scene needed.


func test_sight_gain_factors() -> void:
	var c := PerceptionConfig.new()
	var base := c.sight_gain(30.0, 0.0, 1.8, 1.5, false, 0.5)
	assert_gt(base, 0.0)
	assert_gt(c.sight_gain(10.0, 0.0, 1.8, 1.5, false, 0.5), base, "closer = faster")
	assert_lt(c.sight_gain(30.0, 0.0, 1.25, 1.5, false, 0.5), base, "crouched = slower")
	assert_lt(c.sight_gain(30.0, 0.0, 0.6, 1.5, false, 0.5), c.sight_gain(30.0, 0.0, 1.25, 1.5, false, 0.5), "prone = slowest")
	assert_lt(c.sight_gain(30.0, 0.0, 1.8, 0.0, false, 0.5), base, "still = slower")
	assert_gt(c.sight_gain(30.0, 0.0, 1.8, 5.5, false, 0.5), base, "sprinting = faster")
	assert_lt(c.sight_gain(30.0, 70.0, 1.8, 1.5, false, 0.5), base, "peripheral = slower")
	assert_eq(c.sight_gain(30.0, 100.0, 1.8, 1.5, false, 0.5), 0.0, "behind = never")
	assert_eq(c.sight_gain(130.0, 0.0, 1.8, 1.5, false, 0.5), 0.0, "beyond range = never")
	assert_gt(c.sight_gain(30.0, 0.0, 1.8, 1.5, true, 0.5), base, "alert = faster")
	assert_gt(c.sight_gain(30.0, 0.0, 1.8, 1.5, false, 1.0), c.sight_gain(30.0, 0.0, 1.8, 1.5, false, 0.0), "experience helps")
	assert_lt(c.sight_certainty(0.9), 0.55, "partial detection only investigates")
	assert_eq(c.sight_certainty(1.0), 1.0)


func test_hearing_model() -> void:
	var c := PerceptionConfig.new()
	assert_almost(c.audible_range(30.0, true), 15.0, 0.001, "walls halve range")
	assert_eq(c.hearing_certainty(31.0, 30.0, false), 0.0, "out of range")
	assert_gt(c.hearing_certainty(5.0, 30.0, false), c.hearing_certainty(25.0, 30.0, false), "clearer when close")
	assert_lt(c.hearing_certainty(1.0, 30.0, false), 0.55, "footsteps only investigate")
	assert_lt(c.hearing_certainty(1.0, 250.0, true), 0.55, "an unseen gunshot only investigates")
	assert_gt(c.hearing_error(50.0, true), c.hearing_error(50.0, false))

