class_name MissionManager
extends Node
## Runs a [MissionData] on the current map (ADR-0008, ADR-0014). Lives in the
## map scene; idle unless a mission was requested. The map provides anchors:
## children of an "Anchors" node (or any node) found by name.

signal started(mission: MissionData)
signal objectives_changed
signal message(text: String)
signal finished(report: MissionReport)

const NPC_SCENE := preload("res://scenes/npc/npc.tscn")
## Zone checks run at this rate (cheap distance tests, not every frame).
const CHECK_INTERVAL := 0.25

## Set by the menu / command line before loading the map.
static var requested: MissionData
static var requested_seed := 0
## Last mission started, so "restart" replays it with the same seed.
static var last_started: MissionData
static var last_seed := 0


## Asks the next loaded map to run [param m] (seed 0 = random).
static func request(m: MissionData, use_seed := 0) -> void:
	requested = m
	requested_seed = use_seed


## Re-requests the last mission with the same seed (pause menu "restart").
static func request_restart() -> void:
	if last_started:
		request(last_started, last_seed)


static func clear_requests() -> void:
	requested = null
	last_started = null

var mission: MissionData
var state: MissionState
var seed_value := 0
var rng := RandomNumberGenerator.new()
var elapsed := 0.0
var running := false
var report: MissionReport
## tag -> Array[NpcAgent]
var spawned := {}
var enemies_killed := 0
var civilians_killed := 0
var squad_losses := 0
var detected := false
var conditions: Conditions
## Event -> whether it happens this run / when a "time:" event fires.
var _event_on := {}
var _event_at := {}
var _check_left := 0.0
var _hold_time := {}
var _fired_timers := {}
var _player: Node3D


func _ready() -> void:
	add_to_group("mission_manager")
	if requested:
		var m := requested
		requested = null
		start.call_deferred(m, requested_seed)
	else:
		resolve_variants(null)


## Starts [param m]. Seed 0 picks a random seed (shown in the report).
func start(m: MissionData, use_seed := 0) -> void:
	mission = m
	seed_value = use_seed if use_seed != 0 else randi_range(1, 999999)
	rng.seed = seed_value
	last_started = m
	last_seed = seed_value
	state = MissionState.new(m)
	elapsed = 0.0
	running = true
	_player = get_tree().get_first_node_in_group("player") as Node3D
	# Separate streams so adding a variation does not reshuffle the others.
	resolve_variants(_stream("variants"))
	conditions = Conditions.pick(_stream("conditions"), m.hours, m.weathers)
	var world := get_tree().get_first_node_in_group(WorldConditions.GROUP) as WorldConditions
	if world:
		world.apply(conditions)
		conditions = world.conditions
	var erng := _stream("events")
	_event_on.clear()
	_event_at.clear()
	for e in m.events:
		_event_on[e] = erng.randf() < e.chance
		if e.trigger.begins_with("time:"):
			_event_at[e] = float(e.trigger.substr(5)) + erng.randf() * e.time_jitter
	var missing := missing_anchors(m)
	if not missing.is_empty():
		push_warning("Mission %s: missing anchors %s" % [m.id, missing])
	_connect_world()
	for g in m.spawn_groups:
		if g.at_start:
			spawn_group(g.tag)
	_place_objects()
	_fire_events("start")
	started.emit(m)
	objectives_changed.emit()


func _stream(purpose: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:%s" % [seed_value, purpose])
	return r


## Every node in group "variant_set" keeps one child, chosen by [param r]
## (the first one when null: maps without a mission), and frees the rest.
func resolve_variants(r: RandomNumberGenerator) -> void:
	for set_node in get_tree().get_nodes_in_group("variant_set"):
		var options := set_node.get_children()
		if options.size() < 2:
			continue
		var keep := r.randi_range(0, options.size() - 1) if r else 0
		for i in options.size():
			if i != keep:
				for n in options[i].find_children("*", "NpcAgent", true, false):
					n.remove_from_group("npc")
				set_node.remove_child(options[i])
				options[i].queue_free()


func missing_anchors(m: MissionData) -> PackedStringArray:
	var out: PackedStringArray = []
	for a in m.required_anchors():
		if anchor(a) == null:
			out.append(a)
	return out


func anchor(anchor_name: String) -> Node3D:
	var scene := get_parent()
	var anchors := scene.get_node_or_null("Anchors")
	if anchors and anchors.has_node(anchor_name):
		return anchors.get_node(anchor_name) as Node3D
	return scene.find_child(anchor_name, true, false) as Node3D


func _physics_process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	_check_left -= delta
	if _check_left > 0.0:
		return
	var dt := CHECK_INTERVAL - _check_left
	_check_left = CHECK_INTERVAL
	_check_zones(dt)
	_check_timers()
	if mission.time_limit > 0.0 and elapsed > mission.time_limit:
		state.fail("Se agotó el tiempo")
	_after_change()


# --- Facts from the world --------------------------------------------------------

func _connect_world() -> void:
	var hp := _player.get_node_or_null("HealthComponent") if _player else null
	if hp:
		hp.died.connect(func() -> void:
			state.fail("Has caído en combate")
			_after_change())
	for n in get_tree().get_nodes_in_group("npc"):
		_watch_npc(n as NpcAgent)
	# NPCs added later (reserves joining the squad, scripted spawns).
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if running and n is NpcAgent:
		_watch_npc(n as NpcAgent)


func _watch_npc(npc: NpcAgent) -> void:
	if npc.died.is_connected(_on_npc_died):
		return
	npc.died.connect(_on_npc_died)
	npc.spotted.connect(_on_spotted)


func _on_npc_died(npc: NpcAgent) -> void:
	if not running:
		return
	if npc.is_civilian():
		civilians_killed += 1
		message.emit("Ha muerto un civil")
		if mission.max_civilian_casualties > 0 and civilians_killed >= mission.max_civilian_casualties:
			state.fail("Demasiadas víctimas civiles")
	elif npc.squad:
		squad_losses += 1
		if mission.max_squad_losses > 0 and squad_losses >= mission.max_squad_losses:
			state.fail("Demasiadas bajas en la escuadra")
	elif Factions.is_hostile(npc.identity.faction, Factions.PLAYER_FACTION):
		enemies_killed += 1
	_check_eliminations()
	_after_change()


func _on_spotted(npc: NpcAgent, target: Node) -> void:
	if not running or not target.is_in_group("player") and not (target is NpcAgent and (target as NpcAgent).squad):
		return
	if not Factions.is_hostile(npc.identity.faction, Factions.PLAYER_FACTION):
		return
	detected = true
	for o in mission.objectives:
		if o.kind == ObjectiveData.Kind.AVOID_DETECTION and state.is_active(o.id):
			state.fail_objective(o.id, "Os han detectado")
	_after_change()


func _check_zones(dt: float) -> void:
	if _player == null:
		return
	for oid in state.active_ids():
		var o := mission.objective(oid)
		match o.kind:
			ObjectiveData.Kind.REACH:
				if _in_zone(o):
					state.complete(oid)
			ObjectiveData.Kind.DEFEND_FOR:
				if _in_zone(o):
					_hold_time[oid] = _hold_time.get(oid, 0.0) + dt
				if _hold_time.get(oid, 0.0) >= o.duration:
					state.complete(oid)
			ObjectiveData.Kind.SURVIVE_FOR:
				_hold_time[oid] = _hold_time.get(oid, 0.0) + dt
				if _hold_time[oid] >= o.duration:
					state.complete(oid)
	_check_eliminations()


func _in_zone(o: ObjectiveData) -> bool:
	var a := anchor(o.anchor)
	return a != null and a.global_position.distance_to(_player.global_position) <= o.radius


func _check_eliminations() -> void:
	for oid in state.active_ids():
		var o := mission.objective(oid)
		if o.kind == ObjectiveData.Kind.ELIMINATE and remaining_targets(o) == 0:
			state.complete(oid)


## NPCs still alive for an ELIMINATE objective.
func remaining_targets(o: ObjectiveData) -> int:
	var n := 0
	for t in targets_of(o):
		if not t.is_dead:
			n += 1
	return n


func targets_of(o: ObjectiveData) -> Array[NpcAgent]:
	var out: Array[NpcAgent] = []
	var a := anchor(o.anchor) if o.anchor != "" else null
	if a:
		for n in a.find_children("*", "NpcAgent", true, false):
			out.append(n as NpcAgent)
	if o.spawn_tag != "":
		for n: NpcAgent in spawned.get(o.spawn_tag, []):
			if is_instance_valid(n):
				out.append(n)
	return out


func _check_timers() -> void:
	for e: MissionEventData in _event_at:
		if elapsed >= float(_event_at[e]):
			_fire_event(e)


# --- Actions ---------------------------------------------------------------------

func _place_objects() -> void:
	for o in mission.objectives:
		if o.kind != ObjectiveData.Kind.INTERACT:
			continue
		var a := anchor(o.anchor)
		if a == null:
			continue
		var obj := MissionObject.new()
		obj.name = "Objective_" + o.id
		obj.setup(o.object_name)
		get_parent().add_child(obj)
		obj.global_position = a.global_position
		var oid := o.id
		obj.used.connect(func(_x: MissionObject) -> void:
			if state.is_active(oid):
				state.complete(oid)
				_after_change())


## Spawns the group tagged [param tag] using the mission RNG (same seed, same
## soldiers in the same places).
func spawn_group(tag: String) -> Array[NpcAgent]:
	var out: Array[NpcAgent] = []
	for g in mission.spawn_groups:
		if g.tag != tag or spawned.has(tag):
			continue
		var a := anchor(g.anchor)
		if a == null or g.identities.is_empty():
			continue
		var points: Array[Vector3] = []
		for c in a.get_children():
			if c is Node3D:
				points.append((c as Node3D).global_position)
		if points.is_empty():
			points.append(a.global_position)
		# Seeded shuffle of the spawn points.
		for i in range(points.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp := points[i]
			points[i] = points[j]
			points[j] = tmp
		var count := rng.randi_range(g.count_min, g.count_max)
		var route := anchor(g.patrol_anchor) if g.patrol_anchor != "" else null
		for i in count:
			var npc: NpcAgent = NPC_SCENE.instantiate()
			npc.identity = g.identities[rng.randi_range(0, g.identities.size() - 1)]
			npc.name = "%s_%d" % [tag, i]
			npc.rng_seed = rng.randi_range(1, 1 << 30)
			npc.patrol_route = route
			get_parent().add_child(npc)
			npc.global_position = points[i % points.size()] + Vector3(0, 0.05, 0) + Vector3(i / points.size() * 1.5, 0, 0)
			_watch_npc(npc)
			if g.rally_anchor != "" and anchor(g.rally_anchor):
				var rally := anchor(g.rally_anchor).global_position
				npc.receive_stimulus(Stimulus.make(Stimulus.Kind.RADIO, rally, 0.5))
			out.append(npc)
		spawned[tag] = out
	return out


func _fire_events(trigger: String) -> void:
	for e in mission.events:
		if e.trigger == trigger:
			_fire_event(e)


func _fire_event(e: MissionEventData) -> void:
	if _fired_timers.has(e):
		return
	_fired_timers[e] = true
	if not _event_on.get(e, true):
		return
	if e.message != "":
		message.emit(e.message)
	if e.reveal_objective != "":
		state.reveal(e.reveal_objective)
	if e.spawn_group != "":
		spawn_group(e.spawn_group)
	if e.set_weather >= 0:
		var world := get_tree().get_first_node_in_group(WorldConditions.GROUP) as WorldConditions
		if world:
			world.set_weather(e.set_weather as Conditions.Weather)
			conditions = world.conditions


var _known_done := {}


func _after_change() -> void:
	if state == null:
		return
	for o in mission.objectives:
		if state.is_done(o.id) and not _known_done.has(o.id):
			_known_done[o.id] = true
			message.emit("Objetivo cumplido: " + o.text)
			_fire_events("done:" + o.id)
	objectives_changed.emit()
	if running and state.result != MissionState.Result.RUNNING:
		running = false
		report = MissionReport.from_state(state, seed_value, elapsed)
		report.enemies_killed = enemies_killed
		report.civilians_killed = civilians_killed
		report.squad_losses = squad_losses
		report.detected = detected
		var eq := _player.get_node_or_null("Equipment") if _player else null
		if eq:
			report.shots_fired = int(eq.get("shots_fired"))
		report.squad_status = squad_status()
		report.conditions = conditions.describe() if conditions else ""
		var session := BaseSession.deployed()
		if session:
			session.file_report(report)
		print("MISSION_REPORT " + JSON.stringify(report.to_dict()))
		finished.emit(report)


## Outcome of each squad member who deployed: "dead", "wounded" (below
## 60 % health or bleeding) or "ok".
func squad_status() -> Dictionary:
	var out := {}
	var sq: Squad = (_player.get_node_or_null("Squad") as Squad) if _player else null
	if sq == null:
		return out
	for m in sq.members:
		if not is_instance_valid(m):
			continue
		var hp := m.health
		if m.is_dead:
			out[m.identity.id] = "dead"
		elif hp.ratio() < 0.6 or hp.is_bleeding():
			out[m.identity.id] = "wounded"
		else:
			out[m.identity.id] = "ok"
	return out


## Heading (degrees) from the player to the first active objective with a
## place, for the compass marker; NAN if none.
func objective_heading() -> float:
	if state == null or _player == null:
		return NAN
	for oid in state.active_ids():
		var o := mission.objective(oid)
		if not state.revealed[oid] or o.kind == ObjectiveData.Kind.AVOID_DETECTION or o.kind == ObjectiveData.Kind.SURVIVE_FOR:
			continue
		var a := anchor(o.anchor)
		if a:
			return Compass.bearing(_player.global_position, a.global_position)
	return NAN
