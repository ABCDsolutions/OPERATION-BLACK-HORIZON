class_name HoldBehavior
extends NpcBehavior
## Default: stay put and scan the surroundings.


func _init() -> void:
	name = "Vigilar"


func score(_npc: NpcAgent, _now: float) -> float:
	return 0.1


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	npc.stop()


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	if phase_time > 3.0:
		phase_time = 0.0
		npc.look_at_point(npc.global_position + npc.rng_dir() * 5.0)
