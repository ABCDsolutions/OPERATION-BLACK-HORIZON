class_name MovementConfig
extends Resource
## Tunable locomotion parameters for the player (and, later, humanoid NPCs).
## Speeds are in m/s, distances in metres. Values aim for a grounded,
## infantry-with-gear feel rather than arena-shooter speed.

enum Stance { STAND, CROUCH, PRONE }

@export_group("Speeds")
@export var jog_speed := 3.4
@export var walk_speed := 1.6
@export var sprint_speed := 5.6
@export var crouch_speed := 1.9
@export var crouch_walk_speed := 1.0
@export var prone_speed := 0.65
## Multipliers relative to moving forward.
@export var strafe_multiplier := 0.85
@export var backward_multiplier := 0.65
## Speed multiplier while stamina is exhausted.
@export var exhausted_multiplier := 0.85

@export_group("Inertia")
@export var ground_acceleration := 10.0
@export var ground_deceleration := 12.0
@export var sprint_acceleration := 5.0
@export var air_acceleration := 1.2
@export var prone_acceleration := 3.0

@export_group("Jump and gravity")
@export var jump_velocity := 3.6
@export var gravity := 9.81
## Falls faster than this (m/s) count as hard landings.
@export var hard_landing_speed := 6.0

@export_group("Stance")
@export var stand_height := 1.8
@export var crouch_height := 1.25
@export var prone_height := 0.6
@export var stand_eye_height := 1.66
@export var prone_eye_height := 0.35
@export var capsule_radius := 0.3
## Vertical speed of stance transitions (m/s of capsule height).
@export var stance_change_speed := 3.2

@export_group("Lean")
@export var lean_offset := 0.32
@export var lean_angle_deg := 10.0
@export var lean_speed := 6.0

@export_group("Footsteps")
@export var stride_sprint := 1.7
@export var stride_jog := 1.35
@export var stride_walk := 0.8
@export var stride_crouch := 0.7
@export var stride_prone := 0.9

@export_group("Load")
## Equipment weight carried. Wired to inventory in M2.
@export var load_kg := 18.0
@export var max_load_kg := 45.0
## Fraction of speed lost at max load.
@export var load_speed_penalty := 0.25
## Extra stamina drain factor at max load.
@export var load_stamina_penalty := 0.6


func get_height(stance: int) -> float:
	match stance:
		Stance.CROUCH:
			return crouch_height
		Stance.PRONE:
			return prone_height
	return stand_height


## Eye height for any capsule height between prone and standing.
func eye_height_for(height: float) -> float:
	return remap(height, prone_height, stand_height, prone_eye_height, stand_eye_height)


func base_speed(stance: int, walking: bool, sprinting: bool) -> float:
	match stance:
		Stance.PRONE:
			return prone_speed
		Stance.CROUCH:
			return crouch_walk_speed if walking else crouch_speed
	if sprinting:
		return sprint_speed
	return walk_speed if walking else jog_speed


## [param input] uses the Input.get_vector convention: -y is forward.
func directional_multiplier(input: Vector2) -> float:
	if input.length_squared() < 0.0001:
		return 1.0
	var n := input.normalized()
	var w_fwd := maxf(-n.y, 0.0)
	var w_back := maxf(n.y, 0.0)
	var w_side := absf(n.x)
	return (w_fwd + w_side * strafe_multiplier + w_back * backward_multiplier) / (w_fwd + w_side + w_back)


func load_ratio() -> float:
	return clampf(load_kg / max_load_kg, 0.0, 1.0)


func load_speed_multiplier() -> float:
	return 1.0 - load_speed_penalty * load_ratio()


func load_stamina_multiplier() -> float:
	return 1.0 + load_stamina_penalty * load_ratio()


func stride_length(stance: int, walking: bool, sprinting: bool) -> float:
	match stance:
		Stance.PRONE:
			return stride_prone
		Stance.CROUCH:
			return stride_crouch
	if sprinting:
		return stride_sprint
	return stride_walk if walking else stride_jog


## 0..1 noise of a footstep, consumed by AI hearing (M4) and audio.
func footstep_loudness(stance: int, walking: bool, sprinting: bool) -> float:
	match stance:
		Stance.PRONE:
			return 0.1
		Stance.CROUCH:
			return 0.12 if walking else 0.25
	if sprinting:
		return 1.0
	return 0.2 if walking else 0.55
