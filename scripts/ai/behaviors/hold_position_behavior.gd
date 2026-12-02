class_name HoldPositionBehavior
extends NpcBehavior
## Squad order HOLD / MOVE_TO: go to the slot around the ordered point,
## crouch there and watch the sector.


func _init() -> void:
	name = "Mantener"


func score(npc: NpcAgent, _now: float) -> float:
	var sq := npc.squad
	if sq == null or sq.is_following():
		return 0.0
	var d := FollowBehavior._flat_dist(npc.global_position, sq.slot_for(npc))
	return 0.35 if d < 2.0 else 0.5


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	var sq := npc.squad
	var slot := sq.slot_for(npc)
	var d := FollowBehavior._flat_dist(npc.global_position, slot)
	if d > 1.5:
		npc.set_crouched(false)
		if FollowBehavior._flat_dist(npc.move_target_or_self(), slot) > 1.0 or npc.has_arrived():
			npc.move_to(slot, NpcAgent.Pace.JOG if d > 4.0 else NpcAgent.Pace.WALK)
	else:
		npc.stop()
		npc.set_crouched(true)
	var t := npc.threat(npc.clock)
	npc.look_at_point(t.position if t else npc.global_position + sq.sector_for(npc) * 10.0)
