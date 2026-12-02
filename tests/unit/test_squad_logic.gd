extends TestCase
## Pure parts of the squad: formation geometry and the order wheel.


func test_wedge_slots_behind_and_to_the_sides() -> void:
	var a := Squad.slot_offset(Squad.Formation.WEDGE, 0)
	var b := Squad.slot_offset(Squad.Formation.WEDGE, 1)
	var c := Squad.slot_offset(Squad.Formation.WEDGE, 2)
	assert_gt(a.x, 0.0, "first member to the right")
	assert_lt(b.x, 0.0, "second to the left")
	assert_almost(c.x, 0.0, 0.001, "third behind the leader")
	for v: Vector3 in [a, b, c]:
		assert_gt(v.z, 0.0, "all behind")


func test_column_and_line_shapes() -> void:
	for i in 3:
		assert_lt(absf(Squad.slot_offset(Squad.Formation.COLUMN, i).x), 1.0, "column stays narrow")
		assert_lt(absf(Squad.slot_offset(Squad.Formation.LINE, i).z), 1.0, "line stays abreast")
	assert_gt(Squad.slot_offset(Squad.Formation.COLUMN, 2).z, Squad.slot_offset(Squad.Formation.COLUMN, 0).z)


func test_leader_frame_rotation() -> void:
	# Leader facing north (-Z): "right" is east (+X), "behind" is south (+Z).
	var north := Squad._rotate(Vector3(3, 0, 2), Vector3(0, 0, -1))
	assert_true(north.is_equal_approx(Vector3(3, 0, 2)), str(north))
	# Facing east (+X): right is south (+Z), behind is west (-X).
	var east := Squad._rotate(Vector3(3, 0, 2), Vector3(1, 0, 0))
	assert_true(east.is_equal_approx(Vector3(-2, 0, 3)), str(east))


func test_wheel_selection() -> void:
	var n := OrderWheel.OPTIONS.size()
	assert_eq(OrderWheel.index_for(Vector2(0, -5), n), -1, "dead zone")
	assert_eq(OrderWheel.index_for(Vector2(0, -100), n), 0, "up = first option")
	assert_eq(OrderWheel.index_for(Vector2(30, -100), n), 0, "slightly right of up")
	assert_eq(OrderWheel.index_for(Vector2(100, -60), n), 1, "upper right")
	assert_eq(OrderWheel.index_for(Vector2(-100, -60), n), n - 1, "upper left = last option")
