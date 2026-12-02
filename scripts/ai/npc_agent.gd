class_name NpcAgent
extends CharacterBody3D
## A non-player character built from reusable parts:
##   identity/personality (NpcIdentity) · body with hit zones (HumanoidBody)
##   physical state (HealthComponent, weapon, inventory) · emotions
##   memory of contacts (NpcMemory) · decisions (UtilityBrain + behaviors)
##   locomotion (MovementConfig) · radio comms with allies.
## NPCs only know what reached them as a Stimulus (no omniscience).

signal died(npc: NpcAgent)
signal behavior_changed(npc: NpcAgent, behavior_name: String)
signal fired(origin: Vector3)

enum Pace { WALK, JOG, SPRINT, CROUCH }

const BODY_LAYER := 8
const ZONE_LAYER := 4
const BULLET_MASK := 1 | 2 | 4
const RADIO_RANGE := 45.0
const DEFAULT_MOVEMENT := preload("res://resources/player/default_movement.tres")

## Toggled with F4: shows name, behavior, scores and emotions above NPCs.
static var debug_visible := false

@export var identity: NpcIdentity
@export var patrol_route: Node3D
@export var think_interval := 0.3
## Seed for this NPC's random choices (0 = derive from identity id + name).
@export var rng_seed := 0

var movement: MovementConfig = DEFAULT_MOVEMENT
var health: HealthComponent
var body: HumanoidBody
var memory := NpcMemory.new()
var emotion := EmotionalState.new()
var brain := UtilityBrain.new()
var inventory := Inventory.new()
var weapon_state: WeaponState
var rng := RandomNumberGenerator.new()
var patrol_points: Array[Vector3] = []
var clock := 0.0
var in_cover := false
var cover_from := Vector3.INF
var crouched := false
var move_failed := false
var shots_fired := 0
var is_dead := false

var _move_target := Vector3.INF
var _pace := Pace.WALK
var _look_target := Vector3.INF
var _think_left := 0.0
var _stuck_time := 0.0
var _crouch_amount := 0.0
var _last_damage := -100.0
var _last_attacker: WeakRef
var _shot_audio: AudioStreamPlayer3D
var _debug_label: Label3D
var _capsule: CollisionShape3D


func _ready() -> void:
	add_to_group("npc")
	if identity == null:
		identity = NpcIdentity.new()
	rng.seed = rng_seed if rng_seed != 0 else hash(identity.id + String(name))
	collision_layer = BODY_LAYER
	collision_mask = 1 | 2 | BODY_LAYER
	floor_max_angle = deg_to_rad(46.0)

	_capsule = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	_capsule.shape = cap
	_capsule.position.y = 0.9
	add_child(_capsule)

	health = HealthComponent.new()
	health.name = "HealthComponent"
	add_child(health)
	health.attacked.connect(_on_attacked)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	body = HumanoidBody.new()
	body.name = "Body"
	add_child(body)
	body.build(health, Factions.COLORS.get(identity.faction, Color.GRAY), ZONE_LAYER)

	var wd := identity.weapon if identity.weapon else load("res://resources/weapons/ar_k7_kestrel.tres") as WeaponData
	weapon_state = WeaponState.new(wd)
	var auto := wd.fire_modes.find(WeaponData.FireMode.AUTO)
	if auto >= 0:
		weapon_state.mode_index = auto
	inventory.add_weapon(wd)
	inventory.add_magazines(wd.ammo_type, identity.magazines, wd.magazine_size)
	_shot_audio = AudioStreamPlayer3D.new()
	_shot_audio.stream = wd.shot_sound
	_shot_audio.max_polyphony = 4
	_shot_audio.unit_size = 20.0
	add_child(_shot_audio)
	_shot_audio.tree_exiting.connect(_shot_audio.stop)

	emotion.setup(identity)
	brain.add(HoldBehavior.new())
	brain.add(PatrolBehavior.new())
	brain.add(InvestigateBehavior.new())
	brain.add(TakeCoverBehavior.new())
	brain.add(AttackBehavior.new())
	brain.add(FleeBehavior.new())
	# Stagger thinking so NPCs do not all decide on the same frame.
	_think_left = rng.randf_range(0.0, think_interval)

	if patrol_route:
		for c in patrol_route.get_children():
			if c is Node3D:
				patrol_points.append((c as Node3D).global_position)

	_debug_label = Label3D.new()
	_debug_label.position.y = 2.25
	_debug_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_debug_label.font_size = 40
	_debug_label.pixel_size = 0.004
	_debug_label.outline_size = 8
	_debug_label.no_depth_test = true
	_debug_label.visible = false
	add_child(_debug_label)


# --- Perception entry point ---------------------------------------------------

## The only way knowledge enters the NPC.
func receive_stimulus(stim: Stimulus) -> void:
	if is_dead:
		return
	match stim.kind:
		Stimulus.Kind.ALLY_DOWN:
			emotion.on_ally_down(identity)
		_:
			var is_new := not memory.contacts.has(stim.key())
			var c := memory.remember(stim, clock, identity.faction)
			# Stress comes from new threats and being shot, not from
			# re-confirming a contact already known.
			if c.hostile and stim.certainty >= 0.4 and (is_new or stim.kind == Stimulus.Kind.DAMAGE):
				emotion.on_threat(identity)
	# React soon, but not instantly.
	_think_left = minf(_think_left, identity.reaction_time() * 0.5)


func threat(now: float) -> NpcMemory.Contact:
	return memory.best_threat(now, global_position)


## Sends a radio message to allied NPCs in range.
func broadcast(kind: Stimulus.Kind, pos: Vector3, certainty: float, src: Node = null) -> int:
	var reached := 0
	for n in get_tree().get_nodes_in_group("npc"):
		var other := n as NpcAgent
		if other == self or other.is_dead:
			continue
		if Factions.relation(identity.faction, other.identity.faction) != Factions.Relation.ALLIED:
			continue
		if other.global_position.distance_to(global_position) > RADIO_RANGE:
			continue
		var s := Stimulus.make(kind, pos, certainty, src)
		if kind == Stimulus.Kind.ALLY_DOWN and src == null:
			s.source_faction = -1
		other.receive_stimulus(s)
		reached += 1
	return reached


# --- Main loop -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	clock += delta
	if not is_on_floor():
		velocity.y -= movement.gravity * delta
	if is_dead:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	memory.decay(delta)
	var t := threat(clock)
	emotion.tick(delta, t != null and t.certainty > 0.4)
	# Cover only counts against the threat it was chosen for.
	if in_cover and t and t.position.distance_to(cover_from) > 6.0:
		in_cover = false
	weapon_state.tick_reload(delta, inventory)

	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = think_interval
		var next := brain.evaluate(self, clock)
		if next != brain.current:
			brain.switch_to(self, next)
			behavior_changed.emit(self, next.name)
	if brain.current:
		brain.current.tick(self, delta)
	_locomotion(delta)


func _process(_delta: float) -> void:
	_debug_label.visible = debug_visible and not is_dead
	if not _debug_label.visible:
		return
	var parts: PackedStringArray = []
	var keys := brain.last_scores.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return brain.last_scores[a] > brain.last_scores[b])
	for k: String in keys.slice(0, 3):
		parts.append("%s %.2f" % [k, brain.last_scores[k]])
	var t := threat(clock)
	_debug_label.text = "%s (%s)\n▶ %s\n%s\nPV %d · estrés %.2f · moral %.2f\nContactos %d%s" % [
		identity.display_name, NpcIdentity.ROLE_NAMES[identity.role], brain.current_name(),
		"  ".join(parts), int(health.health), emotion.stress, emotion.morale, memory.contacts.size(),
		(" · amenaza %.0f%%" % (t.certainty * 100.0)) if t else ""]
	_debug_label.modulate = Color(1, 0.55, 0.45) if t else Color(0.8, 1, 0.8)


# --- Locomotion ------------------------------------------------------------------

func move_to(point: Vector3, pace: Pace) -> void:
	_move_target = point
	_pace = pace
	move_failed = false
	_stuck_time = 0.0
	in_cover = false


func stop() -> void:
	_move_target = Vector3.INF
	move_failed = false


func has_arrived() -> bool:
	return _move_target == Vector3.INF and not move_failed


func move_target_or_self() -> Vector3:
	return global_position if _move_target == Vector3.INF else _move_target


func look_at_point(p: Vector3) -> void:
	_look_target = p


func set_crouched(value: bool) -> void:
	crouched = value


func is_facing(p: Vector3, tolerance_deg: float) -> bool:
	var to := p - global_position
	to.y = 0.0
	if to.length_squared() < 0.01:
		return true
	var fwd := -global_basis.z
	fwd.y = 0.0
	return rad_to_deg(fwd.angle_to(to)) <= tolerance_deg


func rng_dir() -> Vector3:
	var a := rng.randf() * TAU
	return Vector3(cos(a), 0.0, sin(a))


func nearest_patrol_index() -> int:
	var best := 0
	for i in patrol_points.size():
		if patrol_points[i].distance_to(global_position) < patrol_points[best].distance_to(global_position):
			best = i
	return best


func _pace_speed() -> float:
	if crouched:
		return movement.crouch_speed
	match _pace:
		Pace.WALK:
			return movement.walk_speed
		Pace.SPRINT:
			return movement.sprint_speed * lerpf(0.75, 1.0, health.leg_speed_multiplier())
		Pace.CROUCH:
			return movement.crouch_speed
	return movement.jog_speed


func _locomotion(delta: float) -> void:
	var target_v := Vector3.ZERO
	if _move_target != Vector3.INF:
		var to := _move_target - global_position
		to.y = 0.0
		if to.length() < 0.5:
			_move_target = Vector3.INF
		else:
			target_v = to.normalized() * _pace_speed() * health.leg_speed_multiplier()
			if _look_target == Vector3.INF or _pace == Pace.SPRINT:
				_face(global_position + to, delta)
	velocity = MovementMath.approach_horizontal(velocity, target_v, 8.0, 10.0, delta)
	if _look_target != Vector3.INF and not (_move_target != Vector3.INF and _pace == Pace.SPRINT):
		_face(_look_target, delta)
	move_and_slide()
	# Stuck detection
	if _move_target != Vector3.INF and MovementMath.horizontal_speed(velocity) < 0.25:
		_stuck_time += delta
		if _stuck_time > 1.5:
			_move_target = Vector3.INF
			move_failed = true
	else:
		_stuck_time = 0.0
	_crouch_amount = move_toward(_crouch_amount, 1.0 if crouched else 0.0, delta * 4.0)
	body.set_crouch(_crouch_amount)


func _face(p: Vector3, delta: float) -> void:
	var to := p - global_position
	to.y = 0.0
	if to.length_squared() < 0.01:
		return
	var target_yaw := atan2(-to.x, -to.z)
	rotation.y = rotate_toward(rotation.y, target_yaw, deg_to_rad(300.0) * delta)


# --- Cover ---------------------------------------------------------------------

func find_cover(threat_pos: Vector3) -> Vector3:
	return CoverFinder.find(get_world_3d().direct_space_state, global_position, threat_pos, _own_rids())


func enter_cover(threat_pos: Vector3) -> void:
	in_cover = CoverFinder.is_covered(get_world_3d().direct_space_state, global_position, threat_pos, _own_rids())
	cover_from = threat_pos
	set_crouched(true)


func _own_rids() -> Array[RID]:
	var r := body.zone_rids()
	r.append(get_rid())
	return r


# --- Combat ----------------------------------------------------------------------

func can_fight() -> bool:
	return weapon_state.total_rounds() > 0 or inventory.has_magazine(weapon_state.data.ammo_type)


func start_reload() -> bool:
	return weapon_state.start_reload(inventory)


func recently_damaged(seconds: float) -> bool:
	return clock - _last_damage <= seconds


## Holds or releases the trigger towards [param aim_point]; returns shots fired.
func pull_trigger(delta: float, down: bool, aim_point: Vector3) -> int:
	var shots := weapon_state.update(delta, down, not is_dead)
	for i in shots:
		_fire_at(aim_point)
	return shots


func current_aim_error() -> float:
	var e := identity.aim_error_deg() * (1.0 + emotion.stress * 1.5)
	if MovementMath.horizontal_speed(velocity) > 0.5:
		e *= 1.6
	if recently_damaged(1.0):
		e *= 1.5
	e *= health.arm_sway_multiplier()
	return e


func muzzle_origin() -> Vector3:
	var eye := 1.5 - HumanoidBody.CROUCH_DROP * _crouch_amount
	return global_position + Vector3.UP * eye - global_basis.z * 0.45


func _fire_at(aim_point: Vector3) -> void:
	shots_fired += 1
	var origin := muzzle_origin()
	var dir := Ballistics.spread_direction(aim_point - origin, current_aim_error(), rng)
	var hits := Ballistics.trace(get_world_3d().direct_space_state, origin, dir, weapon_state.data, BULLET_MASK, _own_rids())
	for h: Dictionary in hits:
		var col: Object = h.collider
		if col is HitZone:
			(col as HitZone).apply_hit(h.damage, h.position, dir, self)
		elif col and col.has_method("on_bullet_hit"):
			h["source"] = self
			col.on_bullet_hit(h)
		ImpactEffects.spawn(get_parent(), h.position, h.normal, h.material)
	if _shot_audio and _shot_audio.stream:
		_shot_audio.pitch_scale = rng.randf_range(0.95, 1.05)
		_shot_audio.play()
	fired.emit(origin)


func _on_attacked(source: Node, hit_position: Vector3, direction: Vector3) -> void:
	if is_dead:
		return
	_last_damage = clock
	var guess: Vector3
	var certainty := 0.75
	if source is Node3D:
		_last_attacker = weakref(source)
		var real := (source as Node3D).global_position
		# Knows roughly where the shot came from: error grows with distance.
		var err := real.distance_to(global_position) * 0.08
		guess = real + Vector3(rng.randf_range(-err, err), 0.0, rng.randf_range(-err, err))
	else:
		guess = hit_position - direction.normalized() * 25.0
		certainty = 0.45
	receive_stimulus(Stimulus.make(Stimulus.Kind.DAMAGE, guess, certainty, source))
	broadcast(Stimulus.Kind.RADIO, guess, certainty * 0.75, source)


func _on_damaged(amount: float, _zone: int) -> void:
	emotion.on_damaged(amount, identity)


func _on_died() -> void:
	is_dead = true
	brain.switch_to(self, null)
	body.set_zones_enabled(false)
	collision_layer = 0
	var killer: Node = _last_attacker.get_ref() if _last_attacker else null
	broadcast(Stimulus.Kind.ALLY_DOWN, global_position, 0.0, null)
	if killer:
		broadcast(Stimulus.Kind.RADIO, (killer as Node3D).global_position, 0.5, killer)
	var tw := create_tween()
	tw.tween_property(body, "rotation_degrees:x", -88.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	died.emit(self)
