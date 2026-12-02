class_name VisionSensor
extends RefCounted
## NPC eyesight. Detection builds up gradually per target (distance, angle,
## posture, movement, light) and only through line of sight: walls block it.
## Results reach the NPC as SIGHT stimuli, like any other knowledge.

## Only the static world blocks sight (vegetation/smoke come later).
const SIGHT_MASK := 1
## Dead allies are noticed within this distance.
const BODY_SIGHT_RANGE := 40.0

var config: PerceptionConfig
## instance id -> detection level 0..1
var levels := {}
var _confirmed := {}
var _bodies_seen := {}
var _elapsed := 0.0
var _interval := 0.0
var rays_cast := 0


func _init(cfg: PerceptionConfig) -> void:
	config = cfg


func level_of(target: Node) -> float:
	return levels.get(target.get_instance_id(), 0.0)


func max_level() -> float:
	var m := 0.0
	for v: float in levels.values():
		m = maxf(m, v)
	return m


func update(npc: NpcAgent, delta: float) -> void:
	_elapsed += delta
	if _elapsed < _interval:
		return
	var dt := _elapsed
	_elapsed = 0.0
	var eye := npc.eye_position()
	var forward := -npc.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var space := npc.get_world_3d().direct_space_state
	var alert := npc.threat(npc.clock) != null
	var nearest := INF
	var present := {}
	var world := WorldConditions.of(npc)
	var light := world.light_level()
	var visibility := world.visibility_m()

	for node: Node in _candidates(npc):
		var target := node as Node3D
		var id := target.get_instance_id()
		if node is NpcAgent and (node as NpcAgent).is_dead:
			_check_body(npc, node as NpcAgent, eye, forward, space)
			continue
		if node.get("alive") == false:
			continue
		if not Factions.is_hostile(npc.identity.faction, Factions.of(node)):
			continue
		present[id] = true
		var dist := eye.distance_to(target.global_position)
		nearest = minf(nearest, dist)
		var gain := 0.0
		var height := float(node.call("perception_height")) if node.has_method("perception_height") else 1.8
		# A target carrying a lit torch is as visible as in daylight.
		var lit: bool = node.get("flashlight_on") == true
		var target_light := 1.0 if lit else light
		var range_m := config.effective_range(target_light, visibility)
		if dist < range_m:
			var to := target.global_position - npc.global_position
			to.y = 0.0
			var angle := rad_to_deg(forward.angle_to(to.normalized())) if to.length_squared() > 0.01 else 0.0
			if angle <= config.peripheral_fov_deg * 0.5 and _line_of_sight(npc, space, eye, target, height):
				var v: Vector3 = target.get("velocity") if target.get("velocity") != null else Vector3.ZERO
				gain = config.sight_gain(dist, angle, height, Vector2(v.x, v.z).length(), alert, npc.identity.experience, target_light, range_m)
		var level: float = levels.get(id, 0.0)
		if gain > 0.0:
			level = minf(level + gain * dt, 1.0)
		else:
			level = maxf(level - config.forget_rate * dt, 0.0)
		levels[id] = level
		if gain > 0.0 and level >= config.suspicion_threshold:
			var s := Stimulus.make(Stimulus.Kind.SIGHT, target.global_position, config.sight_certainty(level), node)
			s.aim_height = height * 0.6
			npc.receive_stimulus(s)
			if level >= 1.0 and not _confirmed.has(id):
				_confirmed[id] = true
				npc.on_target_confirmed(node)
		elif level < config.suspicion_threshold * 0.5:
			_confirmed.erase(id)
	# Targets that disappeared (freed) are dropped.
	for id: int in levels.keys():
		if not present.has(id):
			levels.erase(id)
			_confirmed.erase(id)
	_interval = config.sight_interval_near if nearest < 40.0 else config.sight_interval_far


func _candidates(npc: NpcAgent) -> Array[Node]:
	var out: Array[Node] = []
	var tree := npc.get_tree()
	for n in tree.get_nodes_in_group("player"):
		out.append(n)
	for n in tree.get_nodes_in_group("npc"):
		if n != npc:
			out.append(n)
	return out


## Visible if the head or the chest can be seen.
func _line_of_sight(npc: NpcAgent, space: PhysicsDirectSpaceState3D, eye: Vector3, target: Node3D, height: float) -> bool:
	for f: float in [0.9, 0.5]:
		var q := PhysicsRayQueryParameters3D.create(eye, target.global_position + Vector3.UP * height * f, SIGHT_MASK, npc.own_rids())
		rays_cast += 1
		if space.intersect_ray(q).is_empty():
			return true
	return false


func _check_body(npc: NpcAgent, other: NpcAgent, eye: Vector3, forward: Vector3, space: PhysicsDirectSpaceState3D) -> void:
	var id := other.get_instance_id()
	if _bodies_seen.has(id) or Factions.relation(npc.identity.faction, other.identity.faction) != Factions.Relation.ALLIED:
		return
	var to := other.global_position - npc.global_position
	if to.length() > BODY_SIGHT_RANGE:
		return
	to.y = 0.0
	if to.length_squared() > 0.01 and rad_to_deg(forward.angle_to(to.normalized())) > config.fov_deg * 0.5:
		return
	if not _line_of_sight(npc, space, eye, other, 0.4):
		return
	_bodies_seen[id] = true
	# Someone killed a comrade here: go and look (unknown culprit).
	npc.receive_stimulus(Stimulus.make(Stimulus.Kind.SIGHT, other.global_position, 0.45))
