class_name NpcBehavior
extends RefCounted
## One thing an NPC can decide to do. The Utility brain asks every behavior
## for a [method score] and runs the winner; each behavior is a small state
## machine with its own [member phase].

var name := "behavior"
var phase := 0
var phase_time := 0.0


## 0..1 desirability right now. Must be cheap and side-effect free.
func score(_npc: NpcAgent, _now: float) -> float:
	return 0.0


func enter(_npc: NpcAgent) -> void:
	phase = 0
	phase_time = 0.0


func tick(_npc: NpcAgent, delta: float) -> void:
	phase_time += delta


func exit(_npc: NpcAgent) -> void:
	pass


func set_phase(p: int) -> void:
	phase = p
	phase_time = 0.0
