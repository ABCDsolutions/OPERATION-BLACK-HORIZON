class_name WeaponState
extends RefCounted
## Ammunition, fire cadence, fire modes and reload timing for one weapon.
## No nodes: the Weapon node asks how many rounds to fire each frame.

signal reloaded
signal dry_fired

var data: WeaponData
var rounds_in_mag := 0
var chambered := false
var mode_index := 0
var is_reloading := false
var reload_left := 0.0

var _cooldown := 0.0
var _burst_left := 0
var _trigger_was_down := false
var _dry_latched := false


func _init(weapon_data: WeaponData, start_rounds := -1) -> void:
	data = weapon_data
	if start_rounds < 0:
		start_rounds = data.magazine_size
	if start_rounds > 0:
		chambered = true
		rounds_in_mag = start_rounds - 1
	mode_index = 0


func fire_mode() -> int:
	return data.fire_modes[mode_index]


func cycle_mode() -> void:
	mode_index = (mode_index + 1) % data.fire_modes.size()
	_burst_left = 0


func total_rounds() -> int:
	return rounds_in_mag + (1 if chambered else 0)


## Advances timers and returns how many rounds fire this frame.
func update(delta: float, trigger_down: bool, can_shoot := true) -> int:
	_cooldown = maxf(_cooldown - delta, -data.fire_interval())
	if is_reloading:
		_trigger_was_down = trigger_down
		return 0
	var pressed_now := trigger_down and not _trigger_was_down
	_trigger_was_down = trigger_down
	if not trigger_down:
		_dry_latched = false
	if pressed_now and fire_mode() == WeaponData.FireMode.BURST:
		_burst_left = data.burst_count
	if not can_shoot:
		_burst_left = 0
		return 0

	var shots := 0
	while _cooldown <= 0.0:
		var want := false
		match fire_mode():
			WeaponData.FireMode.SEMI:
				want = pressed_now and shots == 0
			WeaponData.FireMode.AUTO:
				want = trigger_down
			WeaponData.FireMode.BURST:
				want = _burst_left > 0
		if not want:
			break
		if not chambered:
			if pressed_now and not _dry_latched:
				_dry_latched = true
				dry_fired.emit()
			_burst_left = 0
			break
		_consume_round()
		shots += 1
		_cooldown += data.fire_interval()
		if fire_mode() == WeaponData.FireMode.BURST:
			_burst_left -= 1
	if _cooldown < 0.0 and shots == 0:
		_cooldown = 0.0
	return shots


func _consume_round() -> void:
	if rounds_in_mag > 0:
		rounds_in_mag -= 1
		chambered = true
	else:
		chambered = false


func reload_duration() -> float:
	return data.reload_time if chambered else data.reload_empty_time


## Starts a reload if the inventory has a magazine to use.
func start_reload(inventory: Inventory) -> bool:
	if is_reloading or not inventory.has_magazine(data.ammo_type):
		return false
	if rounds_in_mag >= data.magazine_size:
		return false
	is_reloading = true
	reload_left = reload_duration()
	return true


func cancel_reload() -> void:
	is_reloading = false
	reload_left = 0.0


## Ticks the reload; swaps magazines when it completes.
func tick_reload(delta: float, inventory: Inventory) -> void:
	if not is_reloading:
		return
	reload_left -= delta
	if reload_left > 0.0:
		return
	is_reloading = false
	var new_mag := inventory.take_fullest_magazine(data.ammo_type)
	if new_mag < 0:
		return
	# The old magazine goes back to the pouch with whatever it still holds.
	inventory.store_magazine(data.ammo_type, rounds_in_mag, data.magazine_size)
	rounds_in_mag = new_mag
	if not chambered and rounds_in_mag > 0:
		rounds_in_mag -= 1
		chambered = true
	reloaded.emit()


## Qualitative magazine estimate for the HUD (no exact counter).
func magazine_estimate() -> String:
	var r := float(rounds_in_mag) / float(data.magazine_size)
	if rounds_in_mag == 0:
		return "Vacío"
	if r > 0.9:
		return "Lleno"
	if r > 0.6:
		return "Casi lleno"
	if r > 0.35:
		return "Mitad"
	if r > 0.1:
		return "Poco"
	return "Casi vacío"
