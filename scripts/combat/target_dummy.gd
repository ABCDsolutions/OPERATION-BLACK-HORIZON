class_name TargetDummy
extends Node3D
## Humanoid practice target with head/torso/arm/leg hit zones. Falls when
## "killed" and stands back up after [member reset_time].

signal hit_registered(zone: int, damage: float)
signal knocked_down

@export var reset_time := 4.0
@export var color := Color(0.72, 0.66, 0.5)

var health: HealthComponent
var hits := 0
var _body: HumanoidBody


func _ready() -> void:
	health = HealthComponent.new()
	health.name = "HealthComponent"
	add_child(health)
	health.damaged.connect(func(amount: float, zone: int) -> void:
		hits += 1
		hit_registered.emit(zone, amount))
	health.died.connect(_on_died)
	_body = HumanoidBody.new()
	_body.name = "Pivot"
	add_child(_body)
	_body.build(health, color)


func is_down() -> bool:
	return health.is_dead


func _on_died() -> void:
	knocked_down.emit()
	_body.set_zones_enabled(false)
	var tw := create_tween()
	tw.tween_property(_body, "rotation_degrees:x", -85.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(reset_time)
	tw.tween_property(_body, "rotation_degrees:x", 0.0, 0.6)
	tw.tween_callback(_stand_up)


func _stand_up() -> void:
	health.reset()
	_body.set_zones_enabled(true)
