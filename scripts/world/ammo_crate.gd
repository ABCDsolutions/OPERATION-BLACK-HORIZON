class_name AmmoCrate
extends StaticBody3D
## Refills magazines for the carried weapon and tops up bandages.

const SFX := preload("res://assets/audio/sfx/pickup.wav")

@export var magazines := 6
@export var bandages := 4


func prompt(_user: Object) -> String:
	return "[F] Reabastecer munición"


func interact(user: Object) -> void:
	var eq := user as PlayerEquipment
	if eq == null or eq.weapon == null:
		return
	var d := eq.weapon.data
	eq.inventory.resupply(d.ammo_type, d.magazine_size, magazines)
	eq.inventory.bandages = maxi(eq.inventory.bandages, bandages)
	eq.message.emit("Reabastecido: %d cargadores, %d vendas" % [eq.inventory.magazine_count(d.ammo_type), eq.inventory.bandages])
	var a := AudioStreamPlayer3D.new()
	a.stream = SFX
	a.finished.connect(a.queue_free)
	a.tree_exiting.connect(a.stop)
	add_child(a)
	a.play()
