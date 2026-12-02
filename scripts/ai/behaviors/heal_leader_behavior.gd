class_name HealLeaderBehavior
extends NpcBehavior
## Medic answering the "heal" order: reach the leader and treat them.

enum { MOVE, TREAT }

const TREAT_TIME := 3.0
const HEAL_AMOUNT := 25.0


func _init() -> void:
	name = "Curar"


func score(npc: NpcAgent, _now: float) -> float:
	var sq := npc.squad
	if sq == null or not sq.heal_requested or npc.identity.role != NpcIdentity.Role.MEDIC:
		return 0.0
	return 0.95


func enter(npc: NpcAgent) -> void:
	super.enter(npc)
	npc.set_crouched(false)
	npc.squad.say(npc, "¡Voy, aguanta!")


func tick(npc: NpcAgent, delta: float) -> void:
	super.tick(npc, delta)
	var sq := npc.squad
	var leader := sq.leader()
	var d := FollowBehavior._flat_dist(npc.global_position, leader.global_position)
	match phase:
		MOVE:
			if d > 1.8:
				if FollowBehavior._flat_dist(npc.move_target_or_self(), leader.global_position) > 1.0 or npc.has_arrived():
					npc.move_to(leader.global_position, NpcAgent.Pace.SPRINT)
			else:
				npc.stop()
				npc.set_crouched(true)
				set_phase(TREAT)
		TREAT:
			npc.look_at_point(leader.global_position)
			if d > 3.0:
				set_phase(MOVE)
			elif phase_time >= TREAT_TIME:
				var hp := leader.get_node_or_null("HealthComponent") as HealthComponent
				if hp and not hp.is_dead:
					hp.bandage()
					hp.health = minf(hp.health + HEAL_AMOUNT, hp.max_health)
					hp.healed.emit()
				sq.heal_requested = false
				sq.say(npc, "Listo, puedes seguir.")
