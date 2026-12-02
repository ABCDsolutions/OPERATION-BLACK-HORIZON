class_name InvestigateBehavior
extends NpcBehavior
## Go to where something uncertain happened (a noise, a glimpse, the last
## known position of an enemy that broke contact) and search around it.

enum { MOVE, SEARCH }

const SEARCH_POINTS := 3
const SEARCH_RADIUS := 7.0

var target_key := ""
var _goal := Vector3.ZERO
var _dest := Vector3.ZERO
var _points_left := 0
var _wait := 0.0


func _init() -> void:
	name = "Investigar"


func score(npc: NpcAgent, now: float) -> float:
	var t := npc.threat(now)
	if t == null or npc.squad:
		# Squad members stay with the team; the leader decides where to look.
		return 0.0
	if t.certainty < 0.55 or t.age(now) > 4.0 or not npc.has_clear_shot(t.position + Vector3.UP * t.aim_height):
		return 0.5 + 0.1 * npc.identity.aggression - 0.15 * npc.emotion.stress * npc.identity.caution
	return 0.0


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	var t := npc.threat(npc.clock)
	if t == null:
		return
	target_key = t.key
	_points_left = SEARCH_POINTS
	npc.set_crouched(false)
	_go(npc, t.position)


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	var t: NpcMemory.Contact = npc.memory.contacts.get(target_key)
	match phase:
		MOVE:
			# New information about the same contact: follow it.
			if t and t.position.distance_to(_goal) > 3.0:
				_go(npc, t.position)
			if npc.has_arrived() or npc.move_failed or npc.global_position.distance_to(_dest) < 1.5:
				npc.stop()
				_wait = npc.rng.randf_range(1.0, 2.5)
				npc.look_at_point(npc.global_position + npc.rng_dir() * 6.0)
				set_phase(SEARCH)
		SEARCH:
			if phase_time >= _wait:
				if _points_left > 0:
					# Check another spot nearby: corners, behind cover.
					_points_left -= 1
					var p := _goal + npc.rng_dir() * npc.rng.randf_range(3.0, SEARCH_RADIUS)
					_dest = p
					npc.move_to(p, NpcAgent.Pace.WALK)
					npc.look_at_point(p)
					phase = MOVE
					phase_time = 0.0
				else:
					# Nothing found: let it go.
					npc.memory.forget(target_key)


func _go(npc: NpcAgent, p: Vector3) -> void:
	_goal = p
	_dest = p
	var pace := NpcAgent.Pace.JOG if npc.identity.aggression > 0.5 else NpcAgent.Pace.WALK
	npc.move_to(p, pace)
	npc.look_at_point(p)
	set_phase(MOVE)
