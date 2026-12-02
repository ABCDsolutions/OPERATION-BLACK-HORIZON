extends TestCase
## Pure parts of the operations base: loadout weight and the roster.

const AR := preload("res://resources/weapons/ar_k7_kestrel.tres")
const DMR := preload("res://resources/weapons/dmr30_halcon.tres")


func test_loadout_weight_and_limits() -> void:
	var light := Loadout.make(AR, 2, 1)
	var heavy := Loadout.make(AR, 9, 6)
	assert_gt(heavy.weight_kg(), light.weight_kg() + 2.0, "magazines and bandages weigh")
	assert_gt(light.weight_kg(), 12.0 + AR.weight_kg - 0.01, "base gear + weapon")
	var clamped := Loadout.make(DMR, 99, -3)
	assert_eq(clamped.magazines, Loadout.MAX_MAGAZINES)
	assert_eq(clamped.bandages, 0)
	assert_eq(Loadout.make(DMR, 0, 0).magazines, 1, "at least the loaded magazine")
	var inv := Loadout.make(DMR, 4, 2).to_inventory()
	assert_eq(inv.magazine_count(DMR.ammo_type), 4)
	assert_eq(inv.bandages, 2)


func test_roster_outcomes() -> void:
	var r := Roster.with_members(["a", "b", "c"])
	assert_eq(r.available_ids().size(), 3)
	r.apply_outcome({"a": "ok", "b": "wounded", "c": "dead"})
	assert_eq(r.status("a"), Roster.Status.FIT)
	assert_eq(r.status("b"), Roster.Status.WOUNDED)
	assert_eq(r.status("c"), Roster.Status.KIA)
	assert_eq(r.available_ids(), PackedStringArray(["a"]), "wounded and fallen stay at base")
	# Next operation without b: b recovers; c never comes back.
	r.apply_outcome({"a": "ok"})
	assert_eq(r.status("b"), Roster.Status.FIT)
	assert_eq(r.status("c"), Roster.Status.KIA)
	assert_eq(r.members["a"].operations, 2)
	assert_eq(r.members["b"].operations, 1)
	r.apply_outcome({"c": "ok"})
	assert_eq(r.status("c"), Roster.Status.KIA, "the dead do not deploy again")


func test_roster_round_trip() -> void:
	var r := Roster.with_members(["a", "b"])
	r.apply_outcome({"a": "wounded"})
	var copy := Roster.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_eq(copy.status("a"), Roster.Status.WOUNDED)
	assert_eq(copy.members["a"].recovery, 1)
	assert_eq(copy.available_ids(), PackedStringArray(["b"]))


func test_session_files_reports() -> void:
	var s := BaseSession.new()
	var rep := MissionReport.new()
	rep.mission_id = "x"
	rep.success = true
	rep.squad_status = {"horizon_okafor": "dead"}
	s.file_report(rep)
	assert_eq(s.operations_log.size(), 1)
	assert_eq(s.successes(), 1)
	assert_eq(s.roster.status("horizon_okafor"), Roster.Status.KIA)
	assert_eq(s.roster.available_ids().size(), 2)
