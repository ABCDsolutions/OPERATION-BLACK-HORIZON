extends TestCase


func test_takes_fullest_magazine() -> void:
	var inv := Inventory.new()
	inv.add_magazines("K5", 1, 30, 12)
	inv.add_magazines("K5", 1, 30, 30)
	inv.add_magazines("K5", 1, 30, 5)
	assert_eq(inv.take_fullest_magazine("K5"), 30)
	assert_eq(inv.take_fullest_magazine("K5"), 12)
	assert_eq(inv.magazine_count("K5"), 1)


func test_empty_magazines_dropped_partial_kept() -> void:
	var inv := Inventory.new()
	inv.store_magazine("K5", 0, 30)
	assert_eq(inv.magazine_count("K5"), 0)
	inv.store_magazine("K5", 7, 30)
	assert_eq(inv.total_rounds("K5"), 7)


func test_no_magazine_returns_minus_one() -> void:
	var inv := Inventory.new()
	assert_eq(inv.take_fullest_magazine("K7"), -1)
	assert_false(inv.has_magazine("K7"))


func test_weight_tracks_contents() -> void:
	var inv := Inventory.new()
	var base := inv.total_weight()
	inv.add_weapon(load("res://resources/weapons/ar_k7_kestrel.tres"))
	assert_almost(inv.total_weight() - base, 3.6, 0.001)
	var before := inv.total_weight()
	inv.add_magazines("K5", 4, 30)
	assert_almost(inv.total_weight() - before, 4 * (Inventory.MAG_EMPTY_KG + 30 * 0.012), 0.001)


func test_resupply_fills_and_tops_up() -> void:
	var inv := Inventory.new()
	inv.add_magazines("K5", 2, 30, 3)
	inv.resupply("K5", 30, 6)
	assert_eq(inv.magazine_count("K5"), 6)
	assert_eq(inv.total_rounds("K5"), 180)


func test_bandages() -> void:
	var inv := Inventory.new()
	inv.bandages = 1
	assert_true(inv.use_bandage())
	assert_false(inv.use_bandage())
