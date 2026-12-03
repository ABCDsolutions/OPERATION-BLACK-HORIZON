class_name AttackBehavior
extends NpcBehavior
## Engage the believed threat position: aim (reaction time), fire a burst,
## pause. From cover the NPC rises to fire and ducks to pause/reload.

enum { AIM, FIRE, PAUSE, RELOAD }

var _burst_left := 0
var _pause := 0.5


func _init() -> void:
	name = "Atacar"


func score(npc: NpcAgent, now: float) -> float:
	var t := npc.threat(now)
	if t == null or t.certainty < 0.5 or t.age(now) > 4.0 or not npc.can_fight():
		return 0.0
	if npc.squad and not npc.squad.may_engage():
		return 0.0
	# Nothing to shoot at from here (e.g. a radio report behind a wall):
	# better go and look, unless being shot at right now.
	if not npc.recently_damaged(3.0) and not npc.has_clear_shot(t.position + Vector3.UP * t.aim_height):
		return 0.0
	var id := npc.identity
	var s := 0.45 + 0.3 * id.aggression + 0.2 * t.certainty
	s -= 0.35 * npc.emotion.stress * id.caution
	return clampf(s, 0.0, 1.0)


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	npc.stop()
	set_phase(AIM)


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	var t := npc.threat(npc.clock)
	if t == null:
		npc.pull_trigger(delta, false, Vector3.ZERO)
		return
	var aim_point := t.position + Vector3.UP * t.aim_height
	npc.look_at_point(t.position)
	if npc.weapon_state.is_reloading:
		set_phase(RELOAD)
	match phase:
		AIM:
			npc.set_crouched(false)
			npc.pull_trigger(delta, false, aim_point)
			if phase_time >= npc.identity.reaction_time() and npc.is_facing(t.position, 12.0):
				_burst_left = npc.rng.randi_range(2, 5) if npc.weapon_state.fire_mode() == WeaponData.FireMode.AUTO else npc.rng.randi_range(1, 2)
				set_phase(FIRE)
		FIRE:
			if not npc.weapon_state.chambered:
				npc.pull_trigger(delta, false, aim_point)
				if npc.start_reload():
					set_phase(RELOAD)
				return
			# Never fire through a friend: wait for a clear line.
			var shots := npc.pull_trigger(delta, not npc.friendly_in_line(aim_point), aim_point)
			_burst_left -= shots
			if _burst_left <= 0:
				npc.pull_trigger(delta, false, aim_point)
				_pause = npc.rng.randf_range(0.4, 1.3) * lerpf(1.4, 0.8, npc.identity.aggression)
				set_phase(PAUSE)
		PAUSE:
			npc.pull_trigger(delta, false, aim_point)
			if npc.in_cover:
				npc.set_crouched(true)
			if phase_time >= _pause:
				set_phase(AIM)
		RELOAD:
			npc.pull_trigger(delta, false, aim_point)
			if npc.in_cover:
				npc.set_crouched(true)
			if not npc.weapon_state.is_reloading:
				set_phase(AIM)


func exit(npc: NpcAgent) -> void:
	npc.pull_trigger(0.0, false, Vector3.ZERO)
