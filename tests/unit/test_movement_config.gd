extends TestCase

const S := MovementConfig.Stance


func test_speed_ordering() -> void:
	var c := MovementConfig.new()
	var prone := c.base_speed(S.PRONE, false, false)
	var crouch := c.base_speed(S.CROUCH, false, false)
	var walk := c.base_speed(S.STAND, true, false)
	var jog := c.base_speed(S.STAND, false, false)
	var sprint := c.base_speed(S.STAND, false, true)
	assert_lt(prone, walk)
	assert_lt(walk, crouch)
	assert_lt(crouch, jog)
	assert_lt(jog, sprint)


func test_sprint_ignored_out_of_stand() -> void:
	var c := MovementConfig.new()
	assert_eq(c.base_speed(S.CROUCH, false, true), c.crouch_speed)


func test_directional_multipliers() -> void:
	var c := MovementConfig.new()
	assert_almost(c.directional_multiplier(Vector2(0, -1)), 1.0)
	assert_almost(c.directional_multiplier(Vector2(1, 0)), c.strafe_multiplier)
	assert_almost(c.directional_multiplier(Vector2(0, 1)), c.backward_multiplier)
	var diag := c.directional_multiplier(Vector2(1, -1))
	assert_gt(diag, c.strafe_multiplier)
	assert_lt(diag, 1.0)


func test_load_penalty() -> void:
	var c := MovementConfig.new()
	c.load_kg = 0.0
	assert_almost(c.load_speed_multiplier(), 1.0)
	c.load_kg = c.max_load_kg
	assert_almost(c.load_speed_multiplier(), 1.0 - c.load_speed_penalty)
	c.load_kg = c.max_load_kg * 3.0
	assert_almost(c.load_speed_multiplier(), 1.0 - c.load_speed_penalty, 0.0001, "clamped")
	assert_gt(c.load_stamina_multiplier(), 1.0)


func test_eye_height_interpolates() -> void:
	var c := MovementConfig.new()
	assert_almost(c.eye_height_for(c.stand_height), c.stand_eye_height)
	assert_almost(c.eye_height_for(c.prone_height), c.prone_eye_height)
	var crouch_eye := c.eye_height_for(c.crouch_height)
	assert_gt(crouch_eye, c.prone_eye_height)
	assert_lt(crouch_eye, c.crouch_height)


func test_footsteps_quieter_when_careful() -> void:
	var c := MovementConfig.new()
	assert_gt(c.footstep_loudness(S.STAND, false, true), c.footstep_loudness(S.STAND, false, false))
	assert_gt(c.footstep_loudness(S.STAND, false, false), c.footstep_loudness(S.STAND, true, false))
	assert_gt(c.footstep_loudness(S.STAND, false, false), c.footstep_loudness(S.PRONE, false, false))


func test_default_resource_loads() -> void:
	var c := load("res://resources/player/default_movement.tres") as MovementConfig
	assert_true(c != null, "default_movement.tres is a MovementConfig")
