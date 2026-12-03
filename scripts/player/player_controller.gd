class_name PlayerController
extends CharacterBody3D
## First-person locomotion: inertia, stances, sprint/stamina, lean and
## jump. Reads a [PlayerIntent] each physics frame; it does not read devices
## directly except mouse look, so tests and automation can drive it.

signal stance_changed(stance: int)
signal jumped
signal landed(impact_speed: float)
## Emitted per stride. [param loudness] 0..1 feeds AI hearing (M4) and audio.
signal footstep(world_position: Vector3, loudness: float)

const Stance := MovementConfig.Stance
const STANCE_NAMES := ["DE PIE", "AGACHADO", "TUMBADO"]

@export var config: MovementConfig
## When false, devices are ignored and [member intent] is driven externally.
@export var input_enabled := true

@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var head: Node3D = $Head
@onready var lean_pivot: Node3D = $Head/LeanPivot
@onready var camera: Camera3D = $Head/LeanPivot/Camera3D

var intent := PlayerIntent.new()
var stamina := StaminaModel.new()
var stance: int = Stance.STAND
var walk_mode := false
var is_sprinting := false
var current_height := 1.8
var lean_amount := 0.0
## Modifiers written each frame by PlayerEquipment (injuries, aiming...).
var speed_multiplier := 1.0
var sprint_allowed := true
var fov_multiplier := 1.0
var look_multiplier := 1.0
var alive := true
## Weapon torch (L). Lights the way at night but makes the player as
## visible to NPCs as in daylight (M9).
var flashlight_on := false
var _torch: SpotLight3D
## Optional sibling systems driven after locomotion each physics frame.
var equipment: PlayerEquipment
var _look_delta_accum := Vector2.ZERO

var _pitch_deg := 0.0
var _stride_accum := 0.0
var _was_on_floor := true
var _fall_speed := 0.0
var _bob_time := 0.0
var _land_dip := 0.0
var _capsule: CapsuleShape3D


func _ready() -> void:
	if config == null:
		config = MovementConfig.new()
	_capsule = (collision.shape as CapsuleShape3D).duplicate()
	_capsule.radius = config.capsule_radius
	collision.shape = _capsule
	current_height = config.get_height(stance)
	_apply_height(current_height)
	camera.fov = GameSettings.fov
	equipment = get_node_or_null("Equipment") as PlayerEquipment
	if input_enabled:
		capture_mouse(true)


func capture_mouse(captured: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or not alive:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel: Vector2 = event.screen_relative * GameSettings.mouse_sensitivity * look_multiplier
		if GameSettings.invert_y:
			rel.y = -rel.y
		look(rel)
		_look_delta_accum += rel


## Mouse look accumulated since the last call (used for weapon sway).
func consume_look_delta() -> Vector2:
	var d := _look_delta_accum
	_look_delta_accum = Vector2.ZERO
	return d


## A bullet hit the player's capsule: pick the zone from the hit height.
func on_bullet_hit(hit: Dictionary) -> void:
	if equipment == null or equipment.health == null:
		return
	var h: float = (hit.position as Vector3).y - global_position.y
	var zone := HealthComponent.Zone.TORSO
	if h > current_height - 0.25:
		zone = HealthComponent.Zone.HEAD
	elif h < current_height * 0.45:
		zone = HealthComponent.Zone.LEGS
	var src: Node = hit.get("source")
	equipment.health.attacked.emit(src, hit.position, Vector3.ZERO)
	equipment.health.apply_damage(hit.damage, zone, hit.position)


## Rotates the view. [param delta_deg]: x = yaw right, y = pitch down.
func look(delta_deg: Vector2) -> void:
	rotate_y(deg_to_rad(-delta_deg.x))
	var limits := _pitch_limits()
	_pitch_deg = clampf(_pitch_deg - delta_deg.y, limits.x, limits.y)
	head.rotation.x = deg_to_rad(_pitch_deg)


func get_pitch_deg() -> float:
	return _pitch_deg


func _pitch_limits() -> Vector2:
	if stance == Stance.PRONE:
		return Vector2(-35.0, 60.0)
	return Vector2(-88.0, 88.0)


func _physics_process(delta: float) -> void:
	if input_enabled and alive:
		intent.read_from_input()
	if not alive:
		intent.reset()
	_handle_stance_requests()
	_update_sprint_state()
	_update_horizontal(delta)
	_update_vertical(delta)
	move_and_slide()
	_after_move(delta)
	if equipment:
		equipment.physics_step(delta)
	intent.clear_triggers()


func set_flashlight(on: bool) -> void:
	flashlight_on = on
	if on and _torch == null:
		_torch = SpotLight3D.new()
		_torch.name = "Torch"
		_torch.spot_range = 40.0
		_torch.spot_angle = 22.0
		_torch.light_energy = 3.0
		_torch.light_color = Color(1.0, 0.95, 0.85)
		_torch.shadow_enabled = true
		_torch.position = Vector3(0.15, -0.12, -0.3)
		camera.add_child(_torch)
	if _torch:
		_torch.visible = on


# --- Stance -----------------------------------------------------------------

func _handle_stance_requests() -> void:
	if intent.walk_toggle:
		walk_mode = not walk_mode
	if intent.flashlight:
		set_flashlight(not flashlight_on)
	if intent.crouch_toggle:
		request_stance(Stance.STAND if stance == Stance.CROUCH else Stance.CROUCH)
	if intent.prone_toggle:
		if stance == Stance.PRONE:
			if not request_stance(Stance.STAND):
				request_stance(Stance.CROUCH)
		else:
			request_stance(Stance.PRONE)
	# Jumping from a low stance stands the player up instead.
	if intent.jump and stance != Stance.STAND:
		intent.jump = false
		request_stance(Stance.STAND if stance == Stance.CROUCH else Stance.CROUCH)
	# Sprinting from crouch stands up if there is room.
	if intent.sprint and stance == Stance.CROUCH and intent.move.y < -0.5:
		request_stance(Stance.STAND)


## Returns false when there is no room for the requested stance.
func request_stance(new_stance: int) -> bool:
	if new_stance == stance:
		return true
	if config.get_height(new_stance) > current_height + 0.01 and not has_room_for(config.get_height(new_stance)):
		return false
	stance = new_stance
	stance_changed.emit(stance)
	return true


## How tall the player appears to NPC eyes (m): standing, crouched or prone.
func perception_height() -> float:
	return current_height


## True if a capsule of [param height] fits at the current position.
func has_room_for(height: float) -> bool:
	var space := get_world_3d().direct_space_state
	var probe := CapsuleShape3D.new()
	probe.radius = config.capsule_radius * 0.9
	var lift := 0.08
	probe.height = maxf(height - lift, probe.radius * 2.0)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = probe
	params.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (lift + probe.height * 0.5))
	params.exclude = [get_rid()]
	params.collision_mask = collision_mask
	return space.intersect_shape(params, 1).is_empty()


func _apply_height(height: float) -> void:
	_capsule.height = maxf(height, _capsule.radius * 2.0)
	collision.position.y = _capsule.height * 0.5
	head.position.y = config.eye_height_for(height)


# --- Movement ---------------------------------------------------------------

func _update_sprint_state() -> void:
	is_sprinting = (
		intent.sprint
		and stance == Stance.STAND
		and stamina.can_sprint()
		and sprint_allowed
		and intent.move.y < -0.5
		and is_on_floor()
	)
	if is_sprinting:
		walk_mode = false


func target_velocity() -> Vector3:
	var move := intent.move.limit_length(1.0)
	if move.length_squared() < 0.0001:
		return Vector3.ZERO
	var speed := config.base_speed(stance, walk_mode, is_sprinting)
	speed *= config.directional_multiplier(move)
	speed *= config.load_speed_multiplier()
	speed *= speed_multiplier
	if stamina.is_exhausted:
		speed *= config.exhausted_multiplier
	var dir := global_transform.basis * Vector3(move.x, 0.0, move.y)
	dir.y = 0.0
	return dir.normalized() * speed * move.length()


func _update_horizontal(delta: float) -> void:
	var target := target_velocity()
	var accel := config.ground_acceleration
	var decel := config.ground_deceleration
	if not is_on_floor():
		accel = config.air_acceleration
		decel = config.air_acceleration
	elif stance == Stance.PRONE:
		accel = config.prone_acceleration
	elif is_sprinting:
		accel = config.sprint_acceleration
	velocity = MovementMath.approach_horizontal(velocity, target, accel, decel, delta)


func _update_vertical(delta: float) -> void:
	if is_on_floor():
		if intent.jump and stance == Stance.STAND and stamina.can_jump():
			velocity.y = config.jump_velocity
			stamina.consume(stamina.jump_cost * config.load_stamina_multiplier())
			jumped.emit()
	else:
		velocity.y -= config.gravity * delta
		_fall_speed = maxf(_fall_speed, -velocity.y)


func _after_move(delta: float) -> void:
	var target_h := config.get_height(stance)
	if not is_equal_approx(current_height, target_h):
		current_height = move_toward(current_height, target_h, config.stance_change_speed * delta)
		_apply_height(current_height)

	var h_speed := MovementMath.horizontal_speed(velocity)
	var moving := h_speed > 0.2
	stamina.tick(delta, is_sprinting and moving, moving, stance, config.load_stamina_multiplier())

	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		landed.emit(_fall_speed)
		if _fall_speed > config.hard_landing_speed:
			stamina.consume(10.0)
		_land_dip = clampf(_fall_speed * 0.012, 0.0, 0.08)
		_stride_accum = 0.0
		_fall_speed = 0.0
	_was_on_floor = on_floor

	if on_floor and moving:
		_stride_accum += h_speed * delta
		var stride := config.stride_length(stance, walk_mode, is_sprinting)
		if _stride_accum >= stride:
			_stride_accum -= stride
			footstep.emit(global_position, config.footstep_loudness(stance, walk_mode, is_sprinting))

	_update_lean(delta)


func _update_lean(delta: float) -> void:
	var wanted := intent.lean
	if is_sprinting or stance == Stance.PRONE:
		wanted = 0.0
	# Do not lean through walls: shorten the lean if the side is blocked.
	if absf(wanted) > 0.01:
		var from := head.global_position
		var side := global_transform.basis.x * signf(wanted) * (config.lean_offset + 0.15)
		var query := PhysicsRayQueryParameters3D.create(from, from + side, collision_mask, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var free := from.distance_to(hit.position) - 0.15
			wanted = signf(wanted) * clampf(free / config.lean_offset, 0.0, absf(wanted))
	lean_amount = move_toward(lean_amount, wanted, config.lean_speed * delta)
	lean_pivot.position.x = lean_amount * config.lean_offset
	lean_pivot.rotation.z = -deg_to_rad(config.lean_angle_deg) * lean_amount


# --- Camera feel (render frame, cosmetic only) -------------------------------

func _process(delta: float) -> void:
	var h_speed := MovementMath.horizontal_speed(velocity)
	var target_fov := GameSettings.fov * fov_multiplier + (4.0 if is_sprinting and h_speed > 3.0 else 0.0)
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-8.0 * delta))

	var bob := Vector3.ZERO
	if GameSettings.head_bob and is_on_floor() and h_speed > 0.3:
		var stride := config.stride_length(stance, walk_mode, is_sprinting)
		_bob_time += delta * h_speed / stride * PI
		var amp := clampf(h_speed / config.sprint_speed, 0.0, 1.0) * 0.035
		bob = Vector3(cos(_bob_time) * amp * 0.5, -absf(sin(_bob_time)) * amp, 0.0)
	# Breathing when tired, so fatigue reads without looking at the HUD.
	var breath := stamina.breathing_intensity()
	var t := Time.get_ticks_msec() * 0.001
	bob.y += sin(t * (1.6 + breath * 2.0)) * 0.004 * (0.3 + breath)
	_land_dip = move_toward(_land_dip, 0.0, delta * 0.25)
	bob.y -= _land_dip
	camera.position = camera.position.lerp(bob, 1.0 - exp(-14.0 * delta))
