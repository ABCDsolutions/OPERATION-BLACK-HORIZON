class_name Loadout
extends Resource
## What the player takes on an operation, chosen at the base (M8).

const MAX_MAGAZINES := 10
const MAX_BANDAGES := 6

@export var weapon: WeaponData
## Magazines in total, including the one loaded in the weapon.
@export_range(1, 10) var magazines := 5
@export_range(0, 6) var bandages := 3


static func make(w: WeaponData, mags: int, band: int) -> Loadout:
	var l := Loadout.new()
	l.weapon = w
	l.magazines = clampi(mags, 1, MAX_MAGAZINES)
	l.bandages = clampi(band, 0, MAX_BANDAGES)
	return l


## The carried inventory this loadout produces (also gives its weight).
func to_inventory() -> Inventory:
	var inv := Inventory.new()
	inv.bandages = bandages
	if weapon:
		inv.add_weapon(weapon)
		inv.add_magazines(weapon.ammo_type, magazines, weapon.magazine_size)
	return inv


func weight_kg() -> float:
	return to_inventory().total_weight()


func summary() -> String:
	return "%s · %d cargadores · %d vendas · %.1f kg" % [
		weapon.display_name if weapon else "Sin arma", magazines, bandages, weight_kg()]
