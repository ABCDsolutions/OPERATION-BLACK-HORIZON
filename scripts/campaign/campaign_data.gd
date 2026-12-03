class_name CampaignData
extends Resource
## A campaign: operations played in order. Each one unlocks when the
## previous one has been accomplished (M10).

@export var id := ""
@export var title := ""
@export_multiline var description := ""
@export var operations: Array[MissionData] = []


func index_of(m: MissionData) -> int:
	for i in operations.size():
		if operations[i].id == m.id:
			return i
	return -1


## Whether [param m] can be deployed given the accomplished mission ids.
func is_unlocked(m: MissionData, completed: PackedStringArray) -> bool:
	var i := index_of(m)
	if i < 0:
		return false
	return i == 0 or completed.has(operations[i - 1].id)


func is_complete(completed: PackedStringArray) -> bool:
	for m in operations:
		if not completed.has(m.id):
			return false
	return not operations.is_empty()
