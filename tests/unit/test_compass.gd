extends TestCase


func test_cardinal_headings() -> void:
	assert_almost(Compass.heading_from_forward(Vector3(0, 0, -1)), 0.0)
	assert_almost(Compass.heading_from_forward(Vector3(1, 0, 0)), 90.0)
	assert_almost(Compass.heading_from_forward(Vector3(0, 0, 1)), 180.0)
	assert_almost(Compass.heading_from_forward(Vector3(-1, 0, 0)), 270.0)


func test_cardinal_names() -> void:
	assert_eq(Compass.cardinal(0.0), "N")
	assert_eq(Compass.cardinal(359.0), "N")
	assert_eq(Compass.cardinal(44.0), "NE")
	assert_eq(Compass.cardinal(225.0), "SO")
	assert_eq(Compass.cardinal(-90.0), "O")


func test_bearing() -> void:
	assert_almost(Compass.bearing(Vector3(10, 0, 10), Vector3(20, 5, 10)), 90.0)


func test_heading_of_rotated_node() -> void:
	var n := Node3D.new()
	tree.root.add_child(n)
	n.rotation.y = deg_to_rad(-90.0)  # turn right => east
	assert_almost(Compass.heading_of(n), 90.0, 0.01)
	n.free()
