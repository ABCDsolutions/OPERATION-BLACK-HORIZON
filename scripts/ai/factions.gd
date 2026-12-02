class_name Factions
extends RefCounted
## Fictional factions and their default stance towards each other.

enum Id { HORIZON, DORRAK, SABLE, CIVILIAN }
enum Relation { HOSTILE, NEUTRAL, ALLIED }

const NAMES := {
	Id.HORIZON: "TF Horizon",
	Id.DORRAK: "Frente del Dorrak",
	Id.SABLE: "Contratistas Sable",
	Id.CIVILIAN: "Civiles de Valdorra",
}

const COLORS := {
	Id.HORIZON: Color(0.36, 0.42, 0.3),
	Id.DORRAK: Color(0.45, 0.33, 0.26),
	Id.SABLE: Color(0.22, 0.23, 0.25),
	Id.CIVILIAN: Color(0.55, 0.55, 0.6),
}

## Row = who asks, column = about whom. Symmetric by design for now.
const TABLE := {
	Id.HORIZON: {Id.HORIZON: Relation.ALLIED, Id.DORRAK: Relation.HOSTILE, Id.SABLE: Relation.NEUTRAL, Id.CIVILIAN: Relation.NEUTRAL},
	Id.DORRAK: {Id.HORIZON: Relation.HOSTILE, Id.DORRAK: Relation.ALLIED, Id.SABLE: Relation.HOSTILE, Id.CIVILIAN: Relation.NEUTRAL},
	Id.SABLE: {Id.HORIZON: Relation.NEUTRAL, Id.DORRAK: Relation.HOSTILE, Id.SABLE: Relation.ALLIED, Id.CIVILIAN: Relation.NEUTRAL},
	Id.CIVILIAN: {Id.HORIZON: Relation.NEUTRAL, Id.DORRAK: Relation.NEUTRAL, Id.SABLE: Relation.NEUTRAL, Id.CIVILIAN: Relation.ALLIED},
}

## The player belongs to TF Horizon.
const PLAYER_FACTION := Id.HORIZON


static func relation(a: int, b: int) -> int:
	return TABLE.get(a, {}).get(b, Relation.NEUTRAL)


static func is_hostile(a: int, b: int) -> bool:
	return relation(a, b) == Relation.HOSTILE


## Faction of any node: NPCs expose `identity.faction`; the player is HORIZON.
static func of(node: Node) -> int:
	if node == null:
		return -1
	if node.is_in_group("player"):
		return PLAYER_FACTION
	var ident: Variant = node.get("identity")
	if ident is NpcIdentity:
		return (ident as NpcIdentity).faction
	return -1
