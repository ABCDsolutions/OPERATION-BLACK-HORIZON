class_name BaseSession
extends RefCounted
## State carried between the operations base and the operations it
## launches: campaign progress, roster, chosen loadout and the operations
## log (M8, M10). [member current] lives for the whole run of the game; maps
## only consult it while [member in_operation] is set by the base.
## Saved as JSON in [member save_path] after every operation (ADR-0018).

const SQUAD_IDS: PackedStringArray = ["horizon_ivek", "horizon_ferreira", "horizon_okafor"]
## Replacements, in order of arrival, when members fall.
const RESERVE_IDS: PackedStringArray = ["horizon_reserve_duarte", "horizon_reserve_nkemelu", "horizon_reserve_sorin"]
const DEFAULT_WEAPON := preload("res://resources/weapons/ar_k7_kestrel.tres")
const DEFAULT_CAMPAIGN := "res://resources/campaign/campana_paso_dorrak.tres"
const SAVE_VERSION := 1

static var current: BaseSession
## True from "deploy" at the base until the operation's report is filed.
static var in_operation := false
static var save_path := "user://campaign.save"

var campaign: CampaignData
var roster := Roster.with_members(SQUAD_IDS)
var loadout := Loadout.make(DEFAULT_WEAPON, 5, 3)
## One MissionReport.to_dict() per finished operation.
var operations_log: Array[Dictionary] = []
## Ids of the operations accomplished.
var completed: PackedStringArray = []
var operation: MissionData
## Reserves who joined after the last report (shown once at the base).
var new_arrivals: PackedStringArray = []


static func ensure() -> BaseSession:
	if current == null:
		current = BaseSession.new_campaign()
	return current


static func new_campaign(c: CampaignData = null) -> BaseSession:
	var s := BaseSession.new()
	s.campaign = c if c else load(DEFAULT_CAMPAIGN) as CampaignData
	return s


## The session that applies to the map being loaded, or null (free play,
## quick missions from the main menu, tests).
static func deployed() -> BaseSession:
	return current if in_operation else null


static func end_operation() -> void:
	in_operation = false


static func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## Loads [member save_path] into [member current]. Returns false (and keeps
## the current session) if the file is missing, damaged or from a newer version.
static func load_saved() -> bool:
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var data: Variant = JSON.parse_string(f.get_as_text())
	if not (data is Dictionary):
		push_warning("Campaign save is damaged: " + save_path)
		return false
	var s := from_dict(data)
	if s == null:
		return false
	current = s
	return true


func save() -> Error:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return OK


func deploy(m: MissionData, use_seed := 0) -> void:
	operation = m
	in_operation = true
	MissionManager.request(m, use_seed)


func is_unlocked(m: MissionData) -> bool:
	return campaign == null or campaign.is_unlocked(m, completed)


## Files the report: roster changes, reserves, progress, log; then saves.
func file_report(r: MissionReport) -> void:
	roster.apply_outcome(r.squad_status)
	new_arrivals = roster.reinforce(RESERVE_IDS)
	if r.success and not completed.has(r.mission_id):
		completed.append(r.mission_id)
	operations_log.append(r.to_dict())
	save()


func successes() -> int:
	var n := 0
	for e in operations_log:
		if e.success:
			n += 1
	return n


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"campaign": campaign.resource_path if campaign else "",
		"roster": roster.to_dict(),
		"loadout": {"weapon": loadout.weapon.resource_path, "magazines": loadout.magazines, "bandages": loadout.bandages},
		"completed": Array(completed),
		"operation": operation.resource_path if operation else "",
		"log": operations_log,
	}


## Null if [param d] comes from a newer format.
static func from_dict(d: Dictionary) -> BaseSession:
	var version := int(d.get("version", 0))
	if version > SAVE_VERSION or version < 1:
		push_warning("Unsupported campaign save version %d" % version)
		return null
	var c := _load_or_null(String(d.get("campaign", ""))) as CampaignData
	var s := new_campaign(c)
	s.roster = Roster.from_dict(d.get("roster", {}))
	if s.roster.members.is_empty():
		s.roster = Roster.with_members(SQUAD_IDS)
	var l: Dictionary = d.get("loadout", {})
	var w := _load_or_null(String(l.get("weapon", ""))) as WeaponData
	s.loadout = Loadout.make(w if w else DEFAULT_WEAPON, int(l.get("magazines", 5)), int(l.get("bandages", 3)))
	s.completed = PackedStringArray(d.get("completed", []))
	s.operation = _load_or_null(String(d.get("operation", ""))) as MissionData
	for e: Variant in d.get("log", []):
		if e is Dictionary:
			s.operations_log.append(e)
	return s


static func _load_or_null(path: String) -> Resource:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path)
