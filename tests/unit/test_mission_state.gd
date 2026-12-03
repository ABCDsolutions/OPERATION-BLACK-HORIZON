extends TestCase
## Objective bookkeeping without a scene.


func _obj(oid: String, kind := ObjectiveData.Kind.REACH, primary := true, deps: PackedStringArray = []) -> ObjectiveData:
	var o := ObjectiveData.new()
	o.id = oid
	o.text = oid
	o.kind = kind
	o.primary = primary
	o.depends_on = deps
	return o


func _mission() -> MissionData:
	var m := MissionData.new()
	m.id = "t"
	var stealth := _obj("sneak", ObjectiveData.Kind.AVOID_DETECTION, false)
	stealth.until_objective = "a"
	var hidden := _obj("secret", ObjectiveData.Kind.INTERACT, false)
	hidden.hidden = true
	m.objectives = [_obj("a"), stealth, _obj("b"), _obj("exfil", ObjectiveData.Kind.REACH, true, ["a", "b"]), hidden]
	return m


func test_dependencies_unlock_in_order() -> void:
	var s := MissionState.new(_mission())
	assert_true(s.is_active("a"))
	assert_true(s.is_active("b"))
	assert_false(s.is_active("exfil"), "locked until a and b")
	s.complete("a")
	assert_false(s.is_active("exfil"))
	s.complete("b")
	assert_true(s.is_active("exfil"))
	assert_eq(s.result, MissionState.Result.RUNNING)
	s.complete("exfil")
	assert_eq(s.result, MissionState.Result.SUCCESS, "all primaries done")


func test_stealth_succeeds_with_its_objective() -> void:
	var s := MissionState.new(_mission())
	s.complete("a")
	assert_true(s.is_done("sneak"))


func test_secondary_failure_does_not_fail_mission() -> void:
	var s := MissionState.new(_mission())
	s.fail_objective("sneak", "detected")
	assert_eq(s.status["sneak"], MissionState.Status.FAILED)
	assert_eq(s.result, MissionState.Result.RUNNING)
	assert_false(s.complete("sneak"), "a failed objective cannot be completed")


func test_primary_failure_fails_mission() -> void:
	var s := MissionState.new(_mission())
	s.fail_objective("a", "lost")
	assert_eq(s.result, MissionState.Result.FAILURE)
	assert_eq(s.failure_reason, "lost")
	assert_false(s.complete("b"), "nothing changes after the end")


func test_hidden_objectives_and_report() -> void:
	var m := _mission()
	var s := MissionState.new(m)
	var ids: Array = s.visible_objectives().map(func(o: ObjectiveData) -> String: return o.id)
	assert_false("secret" in ids, "hidden until revealed")
	s.reveal("secret")
	ids = s.visible_objectives().map(func(o: ObjectiveData) -> String: return o.id)
	assert_true("secret" in ids)
	s.complete("a")
	var r := MissionReport.from_state(s, 4242, 75.0)
	assert_eq(r.seed_value, 4242)
	assert_false(r.success)
	assert_true("Semilla: 4242" in r.to_text())
	assert_true("1:15" in r.to_text())
	assert_eq(r.to_dict()["objectives"][0]["status"], "DONE")


func test_required_anchors() -> void:
	var m := load("res://resources/missions/ejercicio_cerrojo.tres") as MissionData
	var a := m.required_anchors()
	for n in ["Overwatch", "EnemyPost", "IntelCase", "Extraction", "ReinforcementSpawn", "ReinforcementRally"]:
		assert_true(a.has(n), n)
