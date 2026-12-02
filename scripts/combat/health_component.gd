class_name HealthComponent
extends Node
## Health with body zones, bleeding and limb injuries. Usable without the
## scene tree (call [method tick] manually) so the rules are unit-testable.

signal damaged(amount: float, zone: int)
signal bleeding_changed(rate: float)
signal died
signal healed
## Emitted before damage from a known hit: who (may be null), where, direction.
signal attacked(source: Node, hit_position: Vector3, direction: Vector3)

enum Zone { HEAD, TORSO, ARMS, LEGS }

const ZONE_NAMES := ["CABEZA", "TORSO", "BRAZOS", "PIERNAS"]

@export var max_health := 100.0
@export var zone_multipliers := {
	Zone.HEAD: 4.0, Zone.TORSO: 1.0, Zone.ARMS: 0.6, Zone.LEGS: 0.7,
}
## Hits at or above this (after multipliers) start bleeding.
@export var bleed_threshold := 12.0
## HP/s of bleeding added per point of damage.
@export var bleed_per_damage := 0.02
@export var max_bleed_rate := 4.0
## Seconds of uninterrupted bandaging.
@export var bandage_time := 4.0

var health := 100.0
var bleed_rate := 0.0
## 0..1 per limb zone; 1 = badly injured.
var injury := {Zone.ARMS: 0.0, Zone.LEGS: 0.0}
var is_dead := false
var last_damage_time := -1000.0


func _ready() -> void:
	health = max_health


func _physics_process(delta: float) -> void:
	tick(delta)


func apply_damage(amount: float, zone: int = Zone.TORSO, _hit_position := Vector3.ZERO, _direction := Vector3.ZERO) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var dealt := amount * float(zone_multipliers.get(zone, 1.0))
	health = maxf(health - dealt, 0.0)
	last_damage_time = Time.get_ticks_msec() * 0.001
	if injury.has(zone):
		injury[zone] = clampf(injury[zone] + dealt / 40.0, 0.0, 1.0)
	if dealt >= bleed_threshold and zone != Zone.HEAD:
		bleed_rate = minf(bleed_rate + dealt * bleed_per_damage, max_bleed_rate)
		bleeding_changed.emit(bleed_rate)
	damaged.emit(dealt, zone)
	if health <= 0.0:
		_die()
	return dealt


## Falls faster than [param safe_speed] m/s damage the legs.
func apply_fall(impact_speed: float, safe_speed := 7.0) -> float:
	if impact_speed <= safe_speed:
		return 0.0
	var dmg := (impact_speed - safe_speed) * 12.0
	return apply_damage(dmg / float(zone_multipliers.get(Zone.LEGS, 1.0)), Zone.LEGS)


func tick(delta: float) -> void:
	if is_dead or bleed_rate <= 0.0:
		return
	health = maxf(health - bleed_rate * delta, 0.0)
	if health <= 0.0:
		_die()


## Stops bleeding (called when a bandage finishes).
func bandage() -> void:
	if bleed_rate > 0.0:
		bleed_rate = 0.0
		bleeding_changed.emit(0.0)
	healed.emit()


func is_bleeding() -> bool:
	return bleed_rate > 0.0


func ratio() -> float:
	return health / max_health


## Movement multiplier from leg injuries (1 = healthy, 0.6 = badly hurt).
func leg_speed_multiplier() -> float:
	return 1.0 - 0.4 * injury[Zone.LEGS]


## Aim sway multiplier from arm injuries.
func arm_sway_multiplier() -> float:
	return 1.0 + 2.0 * injury[Zone.ARMS]


func reset() -> void:
	health = max_health
	bleed_rate = 0.0
	injury = {Zone.ARMS: 0.0, Zone.LEGS: 0.0}
	is_dead = false


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	bleed_rate = 0.0
	died.emit()
