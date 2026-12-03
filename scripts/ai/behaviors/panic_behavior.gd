class_name PanicBehavior
extends NpcBehavior
## Civilians when shooting starts: run to the nearest refuge (Marker3D in
## group "refuge") that is not towards the danger, then cower there.

enum { RUN, COWER }


func _init() -> void:
	name = "Refugiarse"


func score(npc: NpcAgent, now: float) -> float:
	return 0.95 if npc.is_panicking(now) else 0.0


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	npc.set_crouched(false)
	npc.move_to(pick_refuge(npc), NpcAgent.Pace.SPRINT)


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	match phase:
		RUN:
			if npc.has_arrived() or npc.move_failed or phase_time > 30.0:
				npc.stop()
				set_phase(COWER)
		COWER:
			npc.set_crouched(true)
			if fmod(phase_time, 2.0) < delta:
				npc.look_at_point(npc.danger_position)


## Nearest refuge whose path does not lead towards the danger; if none,
## 30 m directly away from it.
static func pick_refuge(npc: NpcAgent) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	var away := npc.global_position - npc.danger_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else npc.rng_dir()
	for n in npc.get_tree().get_nodes_in_group("refuge"):
		var p := (n as Node3D).global_position
		var to := p - npc.global_position
		to.y = 0.0
		var d := to.length()
		# Skip refuges that mean running at the shooter (unless very close).
		if d > 4.0 and to.normalized().dot(away) < -0.3:
			continue
		if d < best_d:
			best_d = d
			best = p
	return best if best != Vector3.INF else npc.global_position + away * 30.0
