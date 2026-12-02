class_name NpcMemory
extends RefCounted
## What the NPC believes about other actors. Certainty fades over time; the
## last known position stays where it was last perceived (no omniscience).

class Contact:
	var key := ""
	var position := Vector3.ZERO
	var certainty := 0.0
	var last_update := 0.0
	var hostile := false
	var aim_height := 1.1
	var source: WeakRef

	func age(now: float) -> float:
		return now - last_update

## certainty lost per second
var decay_per_sec := 0.04
## Contacts below this certainty are forgotten.
var forget_below := 0.05
var contacts := {}


func remember(stim: Stimulus, now: float, my_faction: int) -> Contact:
	var k := stim.key()
	var c: Contact = contacts.get(k)
	if c == null:
		c = Contact.new()
		c.key = k
		contacts[k] = c
	# A vague cue (a footstep) must not overwrite a fresher, surer fix
	# (seeing the target) with its error-laden position.
	var keep_position := c.certainty > stim.certainty and c.age(now) < 1.0
	if not keep_position:
		c.position = stim.position
		c.aim_height = stim.aim_height
	c.certainty = maxf(c.certainty, stim.certainty)
	c.last_update = now
	c.source = stim.source
	c.hostile = stim.source_faction < 0 or Factions.is_hostile(my_faction, stim.source_faction)
	return c


func decay(delta: float) -> void:
	for k: String in contacts.keys():
		var c: Contact = contacts[k]
		c.certainty -= decay_per_sec * delta
		if c.certainty < forget_below:
			contacts.erase(k)


## The hostile contact that matters most: certain and recent beats close.
func best_threat(now: float, from: Vector3) -> Contact:
	var best: Contact = null
	var best_score := -INF
	for c: Contact in contacts.values():
		if not c.hostile:
			continue
		var s := c.certainty * 2.0 - c.age(now) * 0.05 - from.distance_to(c.position) * 0.004
		if s > best_score:
			best_score = s
			best = c
	return best


func forget(key: String) -> void:
	contacts.erase(key)


func clear() -> void:
	contacts.clear()
