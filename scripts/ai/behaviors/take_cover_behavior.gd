class_name TakeCoverBehavior
extends NpcBehavior
## Run to a spot hidden from the threat and crouch there; stay down while
## stressed (from cover, Attack takes over when confidence returns).

enum { MOVE, IN_COVER }

var _retry_at := -100.0


func _init() -> void:
	name = "Cubrirse"


func score(npc: NpcAgent, now: float) -> float:
	var t := npc.threat(now)
	if t == null or now < _retry_at:
		return 0.0
	var id := npc.identity
	if npc.in_cover:
		return clampf(0.2 + 0.6 * npc.emotion.stress * (0.5 + id.caution), 0.0, 1.0)
	var s := 0.25 + 0.15 * id.caution
	s += 0.5 * npc.emotion.stress * (0.5 + id.caution)
	s += 0.35 * (1.0 - npc.health.ratio())
	if npc.recently_damaged(3.0):
		s += 0.25
	elif npc.recently_suppressed(2.0):
		s += 0.15
	if npc.weapon_state.is_reloading:
		s += 0.2
	return clampf(s, 0.0, 1.0)


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	if npc.in_cover:
		npc.stop()
		npc.set_crouched(true)
		set_phase(IN_COVER)
		return
	var t := npc.threat(npc.clock)
	if t == null:
		return
	var spot := npc.find_cover(t.position)
	if spot == Vector3.INF:
		# No cover nearby: crouch in place and try again later.
		_retry_at = npc.clock + 4.0
		npc.set_crouched(true)
		npc.stop()
		set_phase(IN_COVER)
		return
	npc.set_crouched(false)
	npc.move_to(spot, NpcAgent.Pace.SPRINT)
	npc.look_at_point(spot)


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	match phase:
		MOVE:
			if npc.has_arrived() or npc.move_failed:
				var t := npc.threat(npc.clock)
				npc.enter_cover(t.position if t else npc.global_position)
				set_phase(IN_COVER)
		IN_COVER:
			npc.set_crouched(true)
