class_name Conditions
extends Resource
## Time of day and weather of an operation (M9). Pure: light, visibility,
## hearing and the look of the sky all derive from these two values.

enum Weather { CLEAR, OVERCAST, RAIN, FOG }

const WEATHER_NAMES := ["Despejado", "Nublado", "Lluvia", "Niebla"]
## Light left on a moonlit night, relative to full day.
const NIGHT_LIGHT := 0.12
const WEATHER_LIGHT := [1.0, 0.8, 0.65, 0.8]
## Distance (m) at which a standing person can still be made out.
const WEATHER_VISIBILITY := [600.0, 500.0, 220.0, 80.0]

## Hours, 0..24.
@export_range(0.0, 24.0) var hour := 10.0
@export var weather: Weather = Weather.CLEAR


static func make(h: float, w: Weather) -> Conditions:
	var c := Conditions.new()
	c.hour = fposmod(h, 24.0)
	c.weather = w
	return c


## Seeded choice among the hours and weathers a mission allows.
static func pick(rng: RandomNumberGenerator, hours: PackedFloat32Array, weathers: PackedInt32Array) -> Conditions:
	var h: float = hours[rng.randi_range(0, hours.size() - 1)] if not hours.is_empty() else 10.0
	var w: int = weathers[rng.randi_range(0, weathers.size() - 1)] if not weathers.is_empty() else 0
	return make(h, w as Weather)


## Sun elevation in degrees: 0 at 06:00 and 18:00, 60 at noon, -60 at midnight.
func sun_elevation() -> float:
	return 60.0 * sin(PI * (hour - 6.0) / 12.0)


## 0 = night, 1 = full day; twilight in between.
func daylight() -> float:
	return smoothstep(-8.0, 12.0, sun_elevation())


func is_night() -> bool:
	return daylight() < 0.15


## Light on the scene for perception (0..1).
func light_level() -> float:
	return lerpf(NIGHT_LIGHT, 1.0, daylight()) * WEATHER_LIGHT[weather]


func visibility_m() -> float:
	return WEATHER_VISIBILITY[weather]


## Rain masks quiet sounds such as footsteps.
func hearing_factor() -> float:
	return 0.6 if weather == Weather.RAIN else 1.0


func time_text() -> String:
	return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]


func period_name() -> String:
	if is_night():
		return "Noche"
	if daylight() < 0.75:
		return "Amanecer" if hour < 12.0 else "Atardecer"
	return "Día"


func describe() -> String:
	return "%s %s · %s" % [period_name(), time_text(), WEATHER_NAMES[weather]]


# --- Presentation (also pure) ----------------------------------------------------

func sun_energy() -> float:
	var day := daylight()
	if day < 0.05:
		return 0.12  # moonlight
	return lerpf(0.25, 1.25, day) * [1.0, 0.45, 0.3, 0.5][weather]


func sun_color() -> Color:
	var day := daylight()
	if day < 0.05:
		return Color(0.55, 0.62, 0.85)
	var c := Color(1.0, 0.62, 0.38).lerp(Color(1.0, 0.94, 0.84), smoothstep(0.2, 0.8, day))
	return c.lerp(Color(0.8, 0.82, 0.85), [0.0, 0.5, 0.7, 0.6][weather])


## Pitch of the directional light (negative = pointing down). At night the
## light is the moon, kept high so shadows stay readable.
func light_pitch() -> float:
	var e := sun_elevation()
	return -maxf(e, 8.0) if e > 0.0 else -35.0


func ambient_energy() -> float:
	return lerpf(0.12, 0.9, daylight()) * (1.1 if weather == Weather.OVERCAST else 1.0)


func fog_density() -> float:
	return [0.0016, 0.003, 0.009, 0.03][weather]


func sky_top() -> Color:
	var night := Color(0.02, 0.03, 0.06)
	var day := Color(0.36, 0.45, 0.56) if weather == Weather.CLEAR else Color(0.42, 0.44, 0.46)
	return night.lerp(day, daylight())


func sky_horizon() -> Color:
	var night := Color(0.05, 0.06, 0.09)
	var day := Color(0.68, 0.66, 0.62) if weather == Weather.CLEAR else Color(0.6, 0.6, 0.6)
	# Cloud and rain wash the sunset colours out.
	var dusk := Color(0.85, 0.55, 0.38).lerp(Color(0.42, 0.42, 0.44), [0.0, 0.6, 0.85, 0.85][weather])
	var d := daylight()
	var c := night.lerp(dusk, smoothstep(0.0, 0.4, d))
	return c.lerp(day, smoothstep(0.4, 0.9, d))
