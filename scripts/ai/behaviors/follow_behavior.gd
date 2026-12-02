class_name FollowBehavior
extends NpcBehavior
## Squad order FOLLOW / REGROUP: keep the formation slot around the leader
## and watch the assigned sector. Pace grows with the distance to the slot.


func _init() -> void:
	name = "Seguir"


func score(npc: NpcAgent, _now: float) -> float:
	var sq := npc.squad
	if sq == null or not sq.is_following():
		return 0.0
	var d := _flat_dist(npc.global_position, sq.slot_for(npc))
	var s := 0.35 if d < 2.5 else 0.45 + clampf((d - 15.0) / 30.0, 0.0, 0.3)
	if sq.order == Squad.Order.REGROUP:
		s = 0.9 if d > 4.0 else 0.4
	return s


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	var sq := npc.squad
	var slot := sq.slot_for(npc)
	var d := _flat_dist(npc.global_position, slot)
	npc.set_crouched(sq.leader_crouched() and d < 6.0)
	if d > 1.5:
		var pace := NpcAgent.Pace.WALK
		if d > 12.0 or sq.order == Squad.Order.REGROUP:
			pace = NpcAgent.Pace.SPRINT
		elif d > 4.0:
			pace = NpcAgent.Pace.JOG
		# Re-path only when the slot moved enough (the leader walks on).
		if _flat_dist(npc.move_target_or_self(), slot) > 1.0 or npc.has_arrived():
			npc.move_to(slot, pace)
	else:
		npc.stop()
	_watch(npc, sq)


func _watch(npc: NpcAgent, sq: Squad) -> void:
	var t := npc.threat(npc.clock)
	if t:
		npc.look_at_point(t.position)
	else:
		npc.look_at_point(npc.global_position + sq.sector_for(npc) * 10.0)


static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
