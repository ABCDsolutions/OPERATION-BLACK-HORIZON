class_name BandageBehavior
extends NpcBehavior
## Bleeding and not under direct fire: crouch and dress the wound.

const DURATION := 4.0


func _init() -> void:
	name = "Vendarse"


func score(npc: NpcAgent, _now: float) -> float:
	if not npc.health.is_bleeding() or npc.recently_damaged(2.0):
		return 0.0
	var t := npc.threat(npc.clock)
	if t and t.certainty > 0.6 and not npc.in_cover:
		return 0.3  # cover first, then bandage
	return 0.75


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	npc.stop()
	npc.set_crouched(true)
	npc.pull_trigger(0.0, false, Vector3.ZERO)
	if npc.squad:
		npc.squad.say(npc, "¡Me vendo, cubridme!")


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	if phase_time >= DURATION:
		npc.health.bandage()
