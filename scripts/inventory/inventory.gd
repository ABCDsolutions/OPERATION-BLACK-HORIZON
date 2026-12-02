class_name Inventory
extends RefCounted
## Carried equipment: weapons, individual magazines (each keeps its own
## round count) and medical supplies. Total weight drives movement load.

signal changed

const MAG_EMPTY_KG := 0.15
const ROUND_KG := {"K5": 0.012, "K7": 0.025}
const BANDAGE_KG := 0.1

## Armour, helmet, vest, water, radio...
var base_gear_kg := 12.0
var weapons: Array[WeaponData] = []
## ammo_type -> Array[int] of rounds per magazine
var magazines := {}
var magazine_capacity := {}
var bandages := 3


func add_weapon(data: WeaponData) -> void:
	weapons.append(data)
	changed.emit()


func add_magazines(ammo_type: String, count: int, capacity: int, rounds := -1) -> void:
	if not magazines.has(ammo_type):
		magazines[ammo_type] = []
	magazine_capacity[ammo_type] = capacity
	for i in count:
		(magazines[ammo_type] as Array).append(capacity if rounds < 0 else rounds)
	changed.emit()


func magazine_count(ammo_type: String) -> int:
	return (magazines.get(ammo_type, []) as Array).size()


func has_magazine(ammo_type: String) -> bool:
	for r: int in magazines.get(ammo_type, []):
		if r > 0:
			return true
	return false


## Removes and returns the fullest magazine, or -1 if none has rounds.
func take_fullest_magazine(ammo_type: String) -> int:
	var mags: Array = magazines.get(ammo_type, [])
	var best := -1
	var best_i := -1
	for i in mags.size():
		if mags[i] > best:
			best = mags[i]
			best_i = i
	if best_i < 0 or best <= 0:
		return -1
	mags.remove_at(best_i)
	changed.emit()
	return best


## Partially used magazines are kept; empty ones are dropped.
func store_magazine(ammo_type: String, rounds: int, capacity: int) -> void:
	if rounds <= 0:
		return
	add_magazines(ammo_type, 1, capacity, rounds)


func total_rounds(ammo_type: String) -> int:
	var t := 0
	for r: int in magazines.get(ammo_type, []):
		t += r
	return t


## Refills pouches up to [param target_count] full magazines.
func resupply(ammo_type: String, capacity: int, target_count: int) -> void:
	var mags: Array = magazines.get(ammo_type, [])
	for i in mags.size():
		mags[i] = capacity
	var missing := target_count - mags.size()
	if missing > 0:
		add_magazines(ammo_type, missing, capacity)
	changed.emit()


func use_bandage() -> bool:
	if bandages <= 0:
		return false
	bandages -= 1
	changed.emit()
	return true


func total_weight() -> float:
	var w := base_gear_kg + bandages * BANDAGE_KG
	for wd in weapons:
		w += wd.weight_kg
	for ammo: String in magazines:
		var per_round: float = ROUND_KG.get(ammo, 0.015)
		for r: int in magazines[ammo]:
			w += MAG_EMPTY_KG + r * per_round
	return w
