class_name Stimulus
extends RefCounted
## Something an NPC became aware of. NPCs only ever learn about the world
## through stimuli: sight, hearing, damage, radio, a comrade down.

enum Kind { SIGHT, SOUND, DAMAGE, RADIO, ALLY_DOWN }

var kind: Kind = Kind.SOUND
## Where the NPC believes the source is (may be inaccurate).
var position := Vector3.ZERO
## 0..1 how sure the NPC is about it.
var certainty := 0.5
## Who caused it, if known. Weak reference: may have been freed.
var source: WeakRef
var source_faction := -1
## Height above [member position] to aim at (centre of mass if seen).
var aim_height := 1.1


static func make(k: Kind, pos: Vector3, cert: float, src: Node = null) -> Stimulus:
	var s := Stimulus.new()
	s.kind = k
	s.position = pos
	s.certainty = clampf(cert, 0.0, 1.0)
	if src:
		s.source = weakref(src)
		s.source_faction = Factions.of(src)
	return s


func source_node() -> Node:
	return source.get_ref() as Node if source else null


func key() -> String:
	var n := source_node()
	if n:
		return "id:%d" % n.get_instance_id()
	# Unknown source: bucket by rough location so repeated stimuli merge.
	return "pos:%d_%d" % [int(position.x / 8.0), int(position.z / 8.0)]
