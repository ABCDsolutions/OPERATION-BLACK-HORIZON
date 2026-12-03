class_name PerceptionConfig
extends Resource
## Tunable senses for NPCs (sight and hearing). Pure maths, no scene access:
## the sensors do the ray casts and feed the results in here.

@export_group("Sight")
## Full-attention field of view (degrees, total).
@export var fov_deg := 110.0
## Peripheral field of view (degrees, total); detection is slower there.
@export var peripheral_fov_deg := 180.0
@export var peripheral_factor := 0.25
## Nothing is seen beyond this distance (daylight, clear weather).
@export var sight_range := 120.0
## Detection gained per second by a standing, walking target at point-blank.
@export var sight_rate := 1.3
## Shape of the distance falloff: (1 - d / range) ^ exponent.
@export var distance_exponent := 1.3
## Below this distance anyone in view is noticed almost at once.
@export var close_range := 3.0
## Rate multiplier when the NPC already knows about a threat.
@export var alert_multiplier := 2.0
## Detection lost per second while the target is out of view.
@export var forget_rate := 0.2
## Detection level that makes the NPC suspicious (investigate).
@export var suspicion_threshold := 0.35
## Sight factor (rate and range) left in total darkness; scales up to 1 with
## the scene's light (see [method light_factor], [Conditions]).
@export var dark_sight_factor := 0.3
## Interval between vision updates (s), close and far from any candidate.
@export var sight_interval_near := 0.2
@export var sight_interval_far := 0.45

@export_group("Hearing")
## A footstep of loudness 1 (sprinting) is audible up to this distance.
@export var footstep_range := 30.0
## A gunshot is audible up to this distance.
@export var gunshot_range := 250.0
## Audible range multiplier when a wall is between source and listener.
@export var occluded_factor := 0.5
## A bullet passing closer than this suppresses the NPC.
@export var near_miss_radius := 2.0


## Detection gained per second for a target in clear view.
## [param angle_deg] is between the NPC's forward and the target.
## [param target_height] is how tall the target stands (1.8 standing,
## ~1.2 crouched, ~0.4 prone); [param target_speed] in m/s.
## [param light] is the scene light on the target (0..1);
## [param range_m] the effective range (night, weather), -1 = [member sight_range].
func sight_gain(distance: float, angle_deg: float, target_height: float, target_speed: float, alert: bool, experience: float, light := 1.0, range_m := -1.0) -> float:
	var max_range := sight_range if range_m < 0.0 else range_m
	if distance >= max_range:
		return 0.0
	var angle := absf(angle_deg)
	var angle_factor := 1.0
	if angle > peripheral_fov_deg * 0.5:
		return 0.0
	if angle > fov_deg * 0.5:
		angle_factor = peripheral_factor
	var dist_factor := pow(1.0 - distance / max_range, distance_exponent)
	if distance < close_range:
		dist_factor *= 4.0
	var size_factor := clampf(target_height / 1.8, 0.2, 1.0)
	# Still targets are hard to spot; movement draws the eye.
	var motion_factor := 0.6 + 0.4 * minf(target_speed / 1.5, 2.5)
	var g := sight_rate * dist_factor * angle_factor * size_factor * motion_factor * light_factor(light)
	g *= lerpf(0.8, 1.2, clampf(experience, 0.0, 1.0))
	if alert:
		g *= alert_multiplier
	return g


## Sight multiplier for a light level (0 = dark, 1 = day).
func light_factor(light: float) -> float:
	return lerpf(dark_sight_factor, 1.0, clampf(light, 0.0, 1.0))


## Effective sight range for the scene's light and the weather's visibility.
func effective_range(light: float, visibility: float) -> float:
	return minf(sight_range * light_factor(light), visibility)


## Certainty sent to memory for a detection level (0..1). Below full
## detection it stays under the "investigate" band of the behaviours.
func sight_certainty(level: float) -> float:
	if level >= 1.0:
		return 1.0
	return 0.25 + 0.25 * clampf(level, 0.0, 1.0)


## Distance at which a sound is heard. [param base_range] is the sound's
## open-air range, [param occluded] whether a wall is in the way.
func audible_range(base_range: float, occluded: bool) -> float:
	return base_range * (occluded_factor if occluded else 1.0)


## Certainty of a heard sound: louder relative to its range = clearer.
func hearing_certainty(distance: float, audible: float, gunshot: bool) -> float:
	if audible <= 0.0 or distance > audible:
		return 0.0
	var clarity := 1.0 - distance / audible
	if gunshot:
		return 0.4 + 0.12 * clarity
	return 0.2 + 0.25 * clarity


## Error radius (m) of where the NPC thinks a sound came from.
func hearing_error(distance: float, occluded: bool) -> float:
	return distance * (0.18 if occluded else 0.1)
