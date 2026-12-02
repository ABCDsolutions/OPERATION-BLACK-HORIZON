class_name HitZone
extends StaticBody3D
## A damageable body part. Bullets that hit it stop and damage [member health].

@export var zone := HealthComponent.Zone.TORSO
@export var health: HealthComponent


func apply_hit(damage: float, hit_position: Vector3, direction: Vector3, source: Node = null) -> void:
	if health:
		health.attacked.emit(source, hit_position, direction)
		health.apply_damage(damage, zone, hit_position, direction)
