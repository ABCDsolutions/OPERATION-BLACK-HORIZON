class_name EmotionalState
extends RefCounted
## Simplified emotions: stress (short term, 0..1) and morale (long term,
## 0..1). Personality scales how events move them.

var stress := 0.0
var morale := 0.8
var stress_decay := 0.08
## Morale slowly recovers towards this while calm.
var morale_baseline := 0.8


func setup(identity: NpcIdentity) -> void:
	morale_baseline = lerpf(0.6, 0.95, identity.discipline)
	morale = morale_baseline


func on_damaged(amount: float, identity: NpcIdentity) -> void:
	stress = minf(stress + amount / 60.0 * lerpf(1.2, 0.7, identity.discipline), 1.0)
	morale = maxf(morale - amount / 250.0 * lerpf(1.3, 0.6, identity.discipline), 0.0)


func on_threat(identity: NpcIdentity) -> void:
	stress = minf(stress + 0.15 * lerpf(1.2, 0.6, identity.discipline), 1.0)


## A bullet cracked close by.
func on_suppressed(identity: NpcIdentity) -> void:
	stress = minf(stress + 0.1 * lerpf(1.3, 0.6, identity.discipline), 1.0)


func on_ally_down(identity: NpcIdentity) -> void:
	stress = minf(stress + 0.3, 1.0)
	morale = maxf(morale - 0.22 * lerpf(0.7, 1.3, identity.loyalty) * lerpf(1.2, 0.7, identity.discipline), 0.0)


func tick(delta: float, in_danger: bool) -> void:
	stress = maxf(stress - stress_decay * delta * (0.3 if in_danger else 1.0), 0.0)
	if not in_danger:
		morale = move_toward(morale, morale_baseline, 0.01 * delta)
