class_name BaseSession
extends RefCounted
## State carried between the operations base and the operations it
## launches: roster, chosen loadout and the operations log (M8).
## [member current] lives for the whole run of the game; it is only
## consulted by maps while [member in_operation] is set by the base.

const SQUAD_IDS: PackedStringArray = ["horizon_ivek", "horizon_ferreira", "horizon_okafor"]
const DEFAULT_WEAPON := preload("res://resources/weapons/ar_k7_kestrel.tres")

static var current: BaseSession
## True from "deploy" at the base until the operation's report is filed.
static var in_operation := false

var roster := Roster.with_members(SQUAD_IDS)
var loadout := Loadout.make(DEFAULT_WEAPON, 5, 3)
## One MissionReport.to_dict() per finished operation.
var operations_log: Array[Dictionary] = []
var operation: MissionData


static func ensure() -> BaseSession:
	if current == null:
		current = BaseSession.new()
	return current


## The session that applies to the map being loaded, or null (free play,
## quick missions from the main menu, tests).
static func deployed() -> BaseSession:
	return current if in_operation else null


static func end_operation() -> void:
	in_operation = false


func deploy(m: MissionData, use_seed := 0) -> void:
	operation = m
	in_operation = true
	MissionManager.request(m, use_seed)


## Files the report: roster changes and operations log.
func file_report(r: MissionReport) -> void:
	roster.apply_outcome(r.squad_status)
	operations_log.append(r.to_dict())


func successes() -> int:
	var n := 0
	for e in operations_log:
		if e.success:
			n += 1
	return n
