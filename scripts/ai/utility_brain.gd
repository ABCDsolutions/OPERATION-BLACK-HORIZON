class_name UtilityBrain
extends RefCounted
## Picks the highest-scoring behavior with hysteresis so NPCs do not
## flicker between choices. Scores are kept for the debug overlay.

var behaviors: Array[NpcBehavior] = []
var current: NpcBehavior
## Bonus for the running behavior when comparing.
var hysteresis := 0.12
var last_scores := {}


func add(b: NpcBehavior) -> void:
	behaviors.append(b)


## Returns the behavior that should run (may be the current one).
func evaluate(npc: NpcAgent, now: float) -> NpcBehavior:
	var best: NpcBehavior = current
	var best_score := -INF
	last_scores.clear()
	for b in behaviors:
		var s := b.score(npc, now)
		last_scores[b.name] = s
		if b == current:
			s += hysteresis
		if s > best_score:
			best_score = s
			best = b
	return best


func switch_to(npc: NpcAgent, b: NpcBehavior) -> void:
	if b == current:
		return
	if current:
		current.exit(npc)
	current = b
	if current:
		current.enter(npc)


func current_name() -> String:
	return current.name if current else "-"
