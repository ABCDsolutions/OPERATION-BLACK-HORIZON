class_name FleeBehavior
extends NpcBehavior
## Morale broke: run away from the threat and hide.

enum { RUN, HIDE }


func _init() -> void:
	name = "Huir"


func score(npc: NpcAgent, now: float) -> float:
	var m := npc.emotion.morale
	if m >= 0.3:
		return 0.0
	var s := (0.3 - m) * 4.0
	if npc.threat(now) == null:
		s *= 0.5
	return clampf(s, 0.0, 1.0)


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	npc.in_cover = false
	var t := npc.threat(npc.clock)
	var away := npc.rng_dir()
	if t:
		away = npc.global_position - t.position
		away.y = 0.0
		away = away.normalized()
	npc.set_crouched(false)
	npc.move_to(npc.global_position + away * 25.0, NpcAgent.Pace.SPRINT)


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	match phase:
		RUN:
			if npc.has_arrived() or npc.move_failed or phase_time > 10.0:
				npc.stop()
				set_phase(HIDE)
		HIDE:
			npc.set_crouched(true)
