class_name PatrolBehavior
extends NpcBehavior
## Walk the patrol route, pausing at each waypoint to look around.

enum { MOVE, WAIT }

var index := -1
var wait_time := 2.0


func _init() -> void:
	name = "Patrullar"


func score(npc: NpcAgent, now: float) -> float:
	if npc.patrol_points.is_empty() or npc.threat(now) != null:
		return 0.0
	return 0.3


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	if index < 0:
		index = npc.nearest_patrol_index()
	npc.set_crouched(false)
	npc.move_to(npc.patrol_points[index], NpcAgent.Pace.WALK)


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	match phase:
		MOVE:
			if npc.has_arrived() or npc.move_failed:
				set_phase(WAIT)
				wait_time = npc.rng.randf_range(1.5, 4.0)
				npc.look_at_point(npc.global_position + npc.rng_dir() * 5.0)
		WAIT:
			if phase_time >= wait_time:
				index = (index + 1) % npc.patrol_points.size()
				npc.move_to(npc.patrol_points[index], NpcAgent.Pace.WALK)
				set_phase(MOVE)
