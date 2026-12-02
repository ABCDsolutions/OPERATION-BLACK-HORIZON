class_name StaminaModel
extends RefCounted
## Short-term stamina: sprinting and jumping spend it, resting recovers it.
## Reaching zero causes exhaustion until stamina climbs back over
## [member recovery_threshold]. Pure logic, no scene dependencies.

signal exhausted
signal recovered

var max_stamina := 100.0
var current := 100.0
var sprint_drain_per_sec := 11.0
var jump_cost := 12.0
var regen_per_sec := 9.0
## Seconds without spending before recovery starts.
var regen_delay := 1.3
var recovery_threshold := 30.0
## Regeneration while moving (not sprinting) is slower.
var moving_regen_multiplier := 0.6
var stance_regen_multiplier := {
	MovementConfig.Stance.STAND: 1.0,
	MovementConfig.Stance.CROUCH: 1.25,
	MovementConfig.Stance.PRONE: 1.6,
}

var is_exhausted := false
var _regen_wait := 0.0


func ratio() -> float:
	return current / max_stamina


func can_sprint() -> bool:
	return not is_exhausted and current > 0.0


func can_jump() -> bool:
	return not is_exhausted and current >= jump_cost * 0.5


func consume(amount: float) -> void:
	if amount <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	_regen_wait = regen_delay
	if current <= 0.0 and not is_exhausted:
		is_exhausted = true
		exhausted.emit()


func tick(delta: float, sprinting: bool, moving: bool, stance: int, drain_multiplier := 1.0) -> void:
	if sprinting:
		consume(sprint_drain_per_sec * drain_multiplier * delta)
		return
	if _regen_wait > 0.0:
		_regen_wait = maxf(_regen_wait - delta, 0.0)
		return
	var rate := regen_per_sec * float(stance_regen_multiplier.get(stance, 1.0))
	if moving:
		rate *= moving_regen_multiplier
	current = minf(current + rate * delta, max_stamina)
	if is_exhausted and current >= recovery_threshold:
		is_exhausted = false
		recovered.emit()


## 0..1, drives breathing audio and (M2) weapon sway.
func breathing_intensity() -> float:
	var b := 1.0 - ratio()
	return clampf(b + (0.35 if is_exhausted else 0.0), 0.0, 1.0)
