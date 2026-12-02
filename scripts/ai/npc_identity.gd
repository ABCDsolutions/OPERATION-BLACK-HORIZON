class_name NpcIdentity
extends Resource
## Who an NPC is. Persistent between missions for squad members (M10 saves
## experience and relationships). Personality traits are 0..1.

enum Role { RIFLEMAN, MARKSMAN, GUNNER, MEDIC, LEADER, CIVILIAN }

const ROLE_NAMES := ["Fusilero", "Tirador", "Ametrallador", "Sanitario", "Jefe de equipo", "Civil"]

@export var id := "npc"
@export var display_name := "Sin nombre"
@export var callsign := ""
@export var faction: Factions.Id = Factions.Id.DORRAK
@export var role: Role = Role.RIFLEMAN
@export var weapon: WeaponData
@export var magazines := 4

@export_group("Personality (0..1)")
## Prefers pushing and shooting over waiting.
@export_range(0, 1) var aggression := 0.5
## Values cover and safety; reacts more to stress.
@export_range(0, 1) var caution := 0.5
## Holds position and fire discipline under pressure; slows morale loss.
@export_range(0, 1) var discipline := 0.5
## Sticks with comrades; ally losses hurt morale more.
@export_range(0, 1) var loyalty := 0.5

@export_group("Experience")
## 0 = recruit, 1 = veteran. Affects reaction time and accuracy.
@export_range(0, 1) var experience := 0.3
## Relationship with other identities by id: -1 (distrust) .. 1 (trust).
@export var relationships := {}


## Seconds from noticing a target to the first aimed shot.
func reaction_time() -> float:
	return lerpf(0.9, 0.3, experience)


## Base aiming error (degrees) before stress and distance.
func aim_error_deg() -> float:
	return lerpf(2.6, 0.8, experience)


func relationship_with(other_id: String) -> float:
	return float(relationships.get(other_id, 0.0))
