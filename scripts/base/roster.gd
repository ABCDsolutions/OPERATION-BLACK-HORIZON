class_name Roster
extends RefCounted
## The fire team between operations: who is fit, wounded (sits out the next
## operation) or killed in action (gone for good). Pure logic (M8).

enum Status { FIT, WOUNDED, KIA }

const STATUS_NAMES := ["Apto", "Herido", "Caído en combate"]
## Operations a wounded member sits out.
const RECOVERY_OPERATIONS := 1

## identity id -> {"status": Status, "recovery": int, "operations": int}
var members := {}


static func with_members(ids: PackedStringArray) -> Roster:
	var r := Roster.new()
	for id in ids:
		r.members[id] = {"status": Status.FIT, "recovery": 0, "operations": 0}
	return r


func status(id: String) -> Status:
	return members[id].status if members.has(id) else Status.KIA


## Members who can deploy on the next operation.
func available_ids() -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in members:
		if members[id].status == Status.FIT:
			out.append(id)
	return out


## Updates the roster with an operation's outcome. [param outcome] maps the
## ids that deployed to "ok", "wounded" or "dead"; the rest recover.
func apply_outcome(outcome: Dictionary) -> void:
	for id: String in members:
		var m: Dictionary = members[id]
		if m.status == Status.KIA:
			continue
		if outcome.has(id):
			m.operations += 1
			match String(outcome[id]):
				"dead":
					m.status = Status.KIA
				"wounded":
					m.status = Status.WOUNDED
					m.recovery = RECOVERY_OPERATIONS
		elif m.status == Status.WOUNDED:
			m.recovery -= 1
			if m.recovery <= 0:
				m.status = Status.FIT


func to_dict() -> Dictionary:
	return members.duplicate(true)


static func from_dict(d: Dictionary) -> Roster:
	var r := Roster.new()
	for id: String in d:
		var m: Dictionary = d[id]
		r.members[id] = {"status": int(m.get("status", 0)), "recovery": int(m.get("recovery", 0)),
			"operations": int(m.get("operations", 0))}
	return r
