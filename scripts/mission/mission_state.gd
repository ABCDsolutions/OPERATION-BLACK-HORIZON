class_name MissionState
extends RefCounted
## Pure bookkeeping of objective states and the mission result. No scene
## access: the MissionManager reports facts, this decides what they mean.

enum Status { LOCKED, ACTIVE, DONE, FAILED }
enum Result { RUNNING, SUCCESS, FAILURE }

var mission: MissionData
var status := {}
var revealed := {}
var result: Result = Result.RUNNING
var failure_reason := ""


func _init(m: MissionData) -> void:
	mission = m
	for o in m.objectives:
		status[o.id] = Status.LOCKED
		revealed[o.id] = not o.hidden
	_unlock()


func is_active(oid: String) -> bool:
	return status.get(oid, Status.LOCKED) == Status.ACTIVE


func is_done(oid: String) -> bool:
	return status.get(oid, Status.LOCKED) == Status.DONE


func active_ids() -> PackedStringArray:
	var out: PackedStringArray = []
	for o in mission.objectives:
		if is_active(o.id):
			out.append(o.id)
	return out


## Objectives the player should see, in order, with their status.
func visible_objectives() -> Array[ObjectiveData]:
	var out: Array[ObjectiveData] = []
	for o in mission.objectives:
		if revealed[o.id] and status[o.id] != Status.LOCKED:
			out.append(o)
	return out


func reveal(oid: String) -> void:
	if revealed.has(oid):
		revealed[oid] = true


## Returns true if the objective changed state.
func complete(oid: String) -> bool:
	if result != Result.RUNNING or not is_active(oid):
		return false
	status[oid] = Status.DONE
	revealed[oid] = true
	# Stealth objectives watching this one succeed with it.
	for o in mission.objectives:
		if o.kind == ObjectiveData.Kind.AVOID_DETECTION and o.until_objective == oid and is_active(o.id):
			status[o.id] = Status.DONE
	_unlock()
	_check_success()
	return true


func fail_objective(oid: String, reason: String) -> bool:
	if result != Result.RUNNING or status.get(oid, Status.LOCKED) in [Status.DONE, Status.FAILED]:
		return false
	status[oid] = Status.FAILED
	var o := mission.objective(oid)
	if o and o.primary:
		fail(reason)
	else:
		_unlock()
		_check_success()
	return true


func fail(reason: String) -> void:
	if result != Result.RUNNING:
		return
	result = Result.FAILURE
	failure_reason = reason


func primary_done_count() -> int:
	var n := 0
	for o in mission.objectives:
		if o.primary and is_done(o.id):
			n += 1
	return n


func _unlock() -> void:
	for o in mission.objectives:
		if status[o.id] != Status.LOCKED:
			continue
		var ready := true
		for dep in o.depends_on:
			if not is_done(dep):
				ready = false
		if ready:
			status[o.id] = Status.ACTIVE


func _check_success() -> void:
	for o in mission.objectives:
		if o.primary and not is_done(o.id):
			return
	result = Result.SUCCESS
