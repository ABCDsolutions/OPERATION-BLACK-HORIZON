class_name WorldConditions
extends Node
## Applies [Conditions] to the map's sky, sun, fog and rain, and is where
## NPC perception reads the light (group "world_conditions"). Missions set
## the conditions at start; `--hour=` / `--weather=` override them (captures).

const GROUP := "world_conditions"

@export var environment: WorldEnvironment
@export var sun: DirectionalLight3D

var conditions := Conditions.new()
var _rain: GPUParticles3D
var _base_sun_yaw := -135.0
var _override := {}
## The map's authored clear-day values; conditions scale them (so a map can
## author its own light, e.g. the HDRI sky of the visual slice).
var _base := {}


## Conditions of the world [param node] is in (day, clear if the map has none).
static func of(node: Node) -> Conditions:
	var w: WorldConditions = null
	if node and node.is_inside_tree():
		w = node.get_tree().get_first_node_in_group(GROUP) as WorldConditions
	# No static default: a static Resource would leak at exit.
	return w.conditions if w else Conditions.new()


func _ready() -> void:
	add_to_group(GROUP)
	if sun:
		_base_sun_yaw = sun.rotation_degrees.y
		_base["sun_energy"] = sun.light_energy
		_base["sun_color"] = sun.light_color
	var env: Environment = environment.environment if environment else null
	if env:
		_base["ambient"] = env.ambient_light_energy
		_base["fog"] = env.fog_density
		_base["sky_energy"] = env.background_energy_multiplier
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hour="):
			_override["hour"] = arg.get_slice("=", 1).to_float()
		elif arg.begins_with("--weather="):
			_override["weather"] = arg.get_slice("=", 1).to_int()
	apply(conditions)


func apply(c: Conditions) -> void:
	conditions = Conditions.make(float(_override.get("hour", c.hour)), int(_override.get("weather", c.weather)) as Conditions.Weather)
	var env: Environment = environment.environment if environment else null
	if env:
		env.fog_density = float(_base.get("fog", 0.0016)) * conditions.fog_density() / Conditions.make(10.0, Conditions.Weather.CLEAR).fog_density()
		env.ambient_light_energy = float(_base.get("ambient", 0.9)) * conditions.ambient_energy() / 0.9
		var sky_mat: ProceduralSkyMaterial = (env.sky.sky_material as ProceduralSkyMaterial) if env.sky else null
		if env.sky and env.sky.sky_material is PanoramaSkyMaterial:
			# Photographed sky: dim it with the daylight and the weather instead of recolouring it.
			env.background_energy_multiplier = float(_base.get("sky_energy", 1.0)) \
				* lerpf(0.02, 1.0, conditions.daylight()) * Conditions.WEATHER_LIGHT[conditions.weather]
		if sky_mat:
			env.fog_light_color = conditions.sky_horizon()
			sky_mat.sky_top_color = conditions.sky_top()
			sky_mat.sky_horizon_color = conditions.sky_horizon()
			sky_mat.ground_horizon_color = conditions.sky_horizon().darkened(0.2)
	if sun:
		sun.rotation_degrees = Vector3(conditions.light_pitch(), _base_sun_yaw, 0.0)
		sun.light_energy = float(_base.get("sun_energy", 1.25)) * conditions.sun_energy() / 1.25
		var tint := conditions.sun_color()
		var day_tint := Conditions.make(10.0, Conditions.Weather.CLEAR).sun_color()
		var authored: Color = _base.get("sun_color", day_tint)
		sun.light_color = Color(authored.r * tint.r / day_tint.r, authored.g * tint.g / day_tint.g, authored.b * tint.b / day_tint.b)
	_set_rain(conditions.weather == Conditions.Weather.RAIN)
	_set_ambience()


var _ambience := {}


## Ambience loops for the conditions (wind, birds or crickets, rain).
func _set_ambience() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var layers := SpatialAudio.ambient_layers(conditions)
	for k: String in _ambience.keys():
		if not layers.has(k):
			(_ambience[k] as AudioStreamPlayer).queue_free()
			_ambience.erase(k)
	for k: String in layers:
		var p: AudioStreamPlayer = _ambience.get(k)
		if p == null:
			p = AudioStreamPlayer.new()
			p.stream = load("res://assets/audio/sfx/%s.wav" % k)
			p.bus = &"Ambient"
			add_child(p)
			p.tree_exiting.connect(p.stop)
			_ambience[k] = p
			p.play.call_deferred()
		p.volume_db = float(layers[k])


func set_weather(w: Conditions.Weather) -> void:
	_override.erase("weather")
	apply(Conditions.make(conditions.hour, w))


func _set_rain(on: bool) -> void:
	if not on:
		if _rain:
			_rain.queue_free()
			_rain = null
		return
	if _rain or DisplayServer.get_name() == "headless":
		return
	_rain = GPUParticles3D.new()
	_rain.name = "Rain"
	_rain.amount = 6000
	_rain.lifetime = 1.2
	_rain.visibility_aabb = AABB(Vector3(-25, -20, -25), Vector3(50, 40, 50))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 0.5, 22)
	pm.direction = Vector3(0.1, -1, 0)
	pm.spread = 3.0
	pm.initial_velocity_min = 16.0
	pm.initial_velocity_max = 20.0
	pm.gravity = Vector3(0, -9.8, 0)
	_rain.process_material = pm
	var drop := QuadMesh.new()
	drop.size = Vector2(0.015, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.8, 0.85, 0.35)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	drop.material = mat
	_rain.draw_pass_1 = drop
	add_child(_rain)


func _process(_delta: float) -> void:
	if _rain:
		var cam := get_viewport().get_camera_3d()
		if cam:
			_rain.global_position = cam.global_position + Vector3(0, 12, 0)
