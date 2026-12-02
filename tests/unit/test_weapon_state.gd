extends TestCase

const AR := preload("res://resources/weapons/ar_k7_kestrel.tres")
const CX := preload("res://resources/weapons/cx11_lince.tres")
const DMR := preload("res://resources/weapons/dmr30_halcon.tres")
const DT := 1.0 / 60.0


func _fire_for(st: WeaponState, frames: int, trigger := true) -> int:
	var shots := 0
	for i in frames:
		shots += st.update(DT, trigger)
	return shots


func test_starts_loaded_and_chambered() -> void:
	var st := WeaponState.new(AR)
	assert_true(st.chambered)
	assert_eq(st.rounds_in_mag, 29)
	assert_eq(st.total_rounds(), 30)


func test_auto_cadence_matches_rpm() -> void:
	var st := WeaponState.new(AR)
	st.mode_index = AR.fire_modes.find(WeaponData.FireMode.AUTO)
	var shots := _fire_for(st, 60)
	assert_almost(shots, AR.rpm / 60.0, 1.01, "rounds in one second")


func test_semi_one_shot_per_press() -> void:
	var st := WeaponState.new(AR)
	assert_eq(st.fire_mode(), WeaponData.FireMode.SEMI)
	assert_eq(_fire_for(st, 30), 1, "holding fires once")
	st.update(DT, false)
	assert_eq(_fire_for(st, 30), 1, "second press fires again")


func test_burst_fires_three() -> void:
	var st := WeaponState.new(CX)
	st.mode_index = CX.fire_modes.find(WeaponData.FireMode.BURST)
	assert_eq(_fire_for(st, 60), 3)
	st.update(DT, false)
	assert_eq(_fire_for(st, 60), 3)


func test_empty_weapon_dry_fires_once_per_press() -> void:
	var st := WeaponState.new(AR, 0)
	var clicks := []
	st.dry_fired.connect(func() -> void: clicks.append(1))
	assert_eq(_fire_for(st, 20), 0)
	assert_eq(clicks.size(), 1)
	st.update(DT, false)
	_fire_for(st, 5)
	assert_eq(clicks.size(), 2)


func test_tactical_reload_keeps_chambered_round() -> void:
	var inv := Inventory.new()
	inv.add_magazines("K5", 2, 30)
	var st := WeaponState.new(AR)
	st.mode_index = 1
	_fire_for(st, 30)  # 6 rounds
	var left_in_mag := st.rounds_in_mag
	assert_true(st.start_reload(inv))
	assert_almost(st.reload_left, AR.reload_time)
	st.tick_reload(AR.reload_time + 0.01, inv)
	assert_false(st.is_reloading)
	assert_eq(st.total_rounds(), 31, "30 in mag + 1 chambered")
	assert_eq(inv.magazine_count("K5"), 2, "partial mag went back to the pouch")
	assert_true(inv.magazines["K5"].has(left_in_mag))


func test_empty_reload_is_slower_and_chambers() -> void:
	var inv := Inventory.new()
	inv.add_magazines("K5", 1, 30)
	var st := WeaponState.new(AR, 0)
	assert_true(st.start_reload(inv))
	assert_almost(st.reload_left, AR.reload_empty_time)
	st.tick_reload(10.0, inv)
	assert_true(st.chambered)
	assert_eq(st.total_rounds(), 30)
	assert_eq(inv.magazine_count("K5"), 0, "empty magazine is dropped")


func test_reload_refused_without_magazines_or_when_full() -> void:
	var inv := Inventory.new()
	var st := WeaponState.new(AR, 10)
	assert_false(st.start_reload(inv), "no magazines")
	inv.add_magazines("K5", 1, 30)
	var full := WeaponState.new(AR)
	full.rounds_in_mag = 30
	assert_false(full.start_reload(inv), "already full")


func test_no_fire_while_reloading_or_blocked() -> void:
	var inv := Inventory.new()
	inv.add_magazines("K5", 1, 30)
	var st := WeaponState.new(AR, 10)
	st.start_reload(inv)
	assert_eq(_fire_for(st, 10), 0)
	var st2 := WeaponState.new(AR)
	assert_eq(st2.update(DT, true, false), 0, "blocked (sprinting)")


func test_cycle_modes() -> void:
	var st := WeaponState.new(CX)
	var seen := []
	for i in 3:
		seen.append(st.fire_mode())
		st.cycle_mode()
	assert_eq(seen, [WeaponData.FireMode.SEMI, WeaponData.FireMode.BURST, WeaponData.FireMode.AUTO])
	assert_eq(st.fire_mode(), WeaponData.FireMode.SEMI, "wraps around")


func test_magazine_estimate() -> void:
	var st := WeaponState.new(AR)
	assert_eq(st.magazine_estimate(), "Lleno")
	st.rounds_in_mag = 14
	assert_eq(st.magazine_estimate(), "Mitad")
	st.rounds_in_mag = 0
	assert_eq(st.magazine_estimate(), "Vacío")


func test_weapon_roster_is_distinct() -> void:
	assert_gt(DMR.damage, AR.damage)
	assert_gt(AR.damage, CX.damage)
	assert_lt(CX.ads_time, AR.ads_time)
	assert_lt(DMR.ads_spread, AR.ads_spread)
	assert_gt(DMR.ads_zoom, AR.ads_zoom)
	assert_eq(AR.ammo_type, CX.ammo_type, "rifle and carbine share K5")
	assert_true(AR.shot_sound != null and CX.shot_sound != null and DMR.shot_sound != null)
