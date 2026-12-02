class_name MissionData
extends Resource
## A mission as data: briefing, objectives, events, failure rules and spawn
## variations. New missions are new .tres files (ADR-0008, ADR-0014).

enum Type { RECON, RESCUE, DEFENSE, PATROL, ESCORT, RETRIEVAL, EVAC, INVESTIGATION, SURVIVAL, INFILTRATION, ASSAULT }

const TYPE_NAMES := ["Reconocimiento", "Rescate", "Defensa", "Patrulla", "Escolta", "Recuperación", "Evacuación",
	"Investigación", "Supervivencia", "Infiltración", "Asalto"]

@export var id := ""
@export var title := ""
@export var type: Type = Type.ASSAULT
@export_file("*.tscn") var map := "res://scenes/maps/test_range.tscn"
@export_multiline var briefing := ""
@export_multiline var intel := ""
@export var objectives: Array[ObjectiveData] = []
@export var spawn_groups: Array[SpawnGroupData] = []
@export var events: Array[MissionEventData] = []
@export_group("Conditions")
## Hours the operation may start at; the seed picks one (M9).
@export var hours: PackedFloat32Array = [10.0]
## Weathers ([enum Conditions.Weather]) the seed picks from; repeat one to
## make it likelier.
@export var weathers: PackedInt32Array = [0]
@export_group("Failure")
## Mission fails when this many squad members are lost (0 = never).
@export var max_squad_losses := 0
## Mission fails when this many civilians die (0 = never).
@export var max_civilian_casualties := 0
## Seconds (0 = no limit).
@export var time_limit := 0.0


func objective(oid: String) -> ObjectiveData:
	for o in objectives:
		if o.id == oid:
			return o
	return null


## Anchors the map must provide.
func required_anchors() -> PackedStringArray:
	var out: PackedStringArray = []
	for o in objectives:
		if o.anchor != "" and not out.has(o.anchor):
			out.append(o.anchor)
	for g in spawn_groups:
		for a in [g.anchor, g.patrol_anchor, g.rally_anchor]:
			if a != "" and not out.has(a):
				out.append(a)
	return out
