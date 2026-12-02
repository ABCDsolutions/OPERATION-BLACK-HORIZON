class_name InvestigateBehavior
extends NpcBehavior
## Go to where something uncertain happened and search the area.

enum { MOVE, SEARCH }

var target_key := ""
var search_time := 5.0


func _init() -> void:
	name = "Investigar"


func score(npc: NpcAgent, now: float) -> float:
	var t := npc.threat(now)
	if t == null:
		return 0.0
	if t.certainty < 0.55 or t.age(now) > 4.0:
		return 0.5 + 0.1 * npc.identity.aggression - 0.15 * npc.emotion.stress * npc.identity.caution
	return 0.0


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	var t := npc.threat(npc.clock)
	if t == null:
		return
	target_key = t.key
	npc.set_crouched(false)
	var pace := NpcAgent.Pace.JOG if npc.identity.aggression > 0.5 else NpcAgent.Pace.WALK
	npc.move_to(t.position, pace)
	npc.look_at_point(t.position)


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	match phase:
		MOVE:
			if npc.has_arrived() or npc.move_failed or npc.global_position.distance_to(npc.move_target_or_self()) < 1.5:
				npc.stop()
				set_phase(SEARCH)
		SEARCH:
			if fmod(phase_time, 1.5) < delta:
				npc.look_at_point(npc.global_position + npc.rng_dir() * 6.0)
			if phase_time >= search_time:
				# Nothing found: let it go.
				npc.memory.forget(target_key)
