class_name SpatialAudio
extends RefCounted
## How a gunshot reaches the listener (M11): far shots switch to a muffled
## distant sample, and a wall between source and listener muffles and
## lowers it. Reverb comes from the "SFX" bus (outdoors) and the
## "Interior" reverb areas placed in buildings by the map generators.

const DISTANT_SHOT := preload("res://assets/audio/sfx/shot_distant.wav")
## Beyond this distance (m) the distant sample replaces the near one.
const DISTANT_FROM := 120.0
const OCCLUDED_DB := -8.0
const OCCLUDED_CUTOFF_HZ := 1200.0
const OPEN_CUTOFF_HZ := 5000.0


## Pure: playback settings for a shot [param distance] metres away.
static func shot_params(distance: float, occluded: bool) -> Dictionary:
	return {
		"distant": distance > DISTANT_FROM,
		"volume_db": OCCLUDED_DB if occluded else 0.0,
		"cutoff_hz": OCCLUDED_CUTOFF_HZ if occluded else OPEN_CUTOFF_HZ,
	}


## Configures [param player] (at the shooter) for the current listener and plays it.
static func play_shot(player: AudioStreamPlayer3D, near_stream: AudioStream, base_db: float, exclude: Array[RID]) -> void:
	var cam := player.get_viewport().get_camera_3d() if player.is_inside_tree() else null
	var params := shot_params(INF, false)
	if cam:
		var from := player.global_position
		var to := cam.global_position
		var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.2, to, 1, exclude)
		var occluded := not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		params = shot_params(from.distance_to(to), occluded)
	player.stream = DISTANT_SHOT if params.distant else near_stream
	player.volume_db = base_db + float(params.volume_db)
	player.attenuation_filter_cutoff_hz = float(params.cutoff_hz)
	player.play()


## Pure: ambience loops and their volume (dB) for the conditions.
static func ambient_layers(c: Conditions) -> Dictionary:
	var out := {"amb_wind": -14.0}
	match c.weather:
		Conditions.Weather.RAIN:
			out["amb_rain"] = -6.0
			out["amb_wind"] = -10.0
		Conditions.Weather.FOG:
			out["amb_wind"] = -20.0
		Conditions.Weather.OVERCAST:
			out["amb_wind"] = -10.0
	if c.weather != Conditions.Weather.RAIN:
		if c.is_night():
			out["amb_crickets"] = -12.0
		elif c.daylight() > 0.3:
			out["amb_birds"] = -14.0
	return out
