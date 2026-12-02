class_name WeaponRack
extends StaticBody3D
## Swaps the carried weapon for the one on the rack.

@export var weapon: WeaponData
@export var magazines := 5


func prompt(user: Object) -> String:
	var eq := user as PlayerEquipment
	if eq and eq.weapon and eq.weapon.data == weapon:
		return weapon.display_name + " (equipada)"
	return "[F] Coger " + (weapon.display_name if weapon else "arma")


func interact(user: Object) -> void:
	var eq := user as PlayerEquipment
	if eq == null or weapon == null or (eq.weapon and eq.weapon.data == weapon):
		return
	eq.give_weapon(weapon, magazines)
	eq.message.emit("%s — %s" % [weapon.display_name, weapon.description])
