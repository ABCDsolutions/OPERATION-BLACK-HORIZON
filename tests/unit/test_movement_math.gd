extends TestCase


func test_acceleration_is_gradual() -> void:
	var v := MovementMath.approach_horizontal(Vector3.ZERO, Vector3(0, 0, -5), 10.0, 12.0, 1.0 / 60.0)
	assert_almost(MovementMath.horizontal_speed(v), 10.0 / 60.0, 0.0001, "one frame of accel")


func test_reaches_target_and_stays() -> void:
	var v := Vector3.ZERO
	for i in 120:
		v = MovementMath.approach_horizontal(v, Vector3(3, 0, 0), 10.0, 12.0, 1.0 / 60.0)
	assert_almost(v.x, 3.0, 0.0001)


func test_deceleration_used_when_stopping() -> void:
	var v := MovementMath.approach_horizontal(Vector3(4, 0, 0), Vector3.ZERO, 2.0, 12.0, 0.1)
	assert_almost(v.x, 4.0 - 1.2, 0.0001)


func test_deceleration_used_when_reversing() -> void:
	var v := MovementMath.approach_horizontal(Vector3(2, 0, 0), Vector3(-2, 0, 0), 1.0, 10.0, 0.1)
	assert_almost(v.x, 1.0, 0.0001)


func test_vertical_velocity_preserved() -> void:
	var v := MovementMath.approach_horizontal(Vector3(0, -3.5, 0), Vector3(1, 0, 0), 10.0, 10.0, 0.05)
	assert_almost(v.y, -3.5)
