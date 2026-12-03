extends Node
## Player-facing settings (graphics, controls, comfort) with persistence.
##
## Graphics presets touch only the Viewport/RenderingServer here. Scene-level
## effects (SSAO, glow, fog, shadow cascades) are applied by
## EnvironmentQuality nodes listening to [signal changed].

signal changed

const SAVE_PATH := "user://settings.cfg"

enum Quality { LOW, MEDIUM, HIGH, ULTRA }

const QUALITY_NAMES := ["Baja", "Media", "Alta", "Ultra"]

## Values per preset. Keep keys in sync with EnvironmentQuality.
const PRESETS := {
	Quality.LOW: {
		"msaa": Viewport.MSAA_DISABLED, "fxaa": true, "render_scale": 0.77,
		"shadow_atlas": 2048, "directional_shadow": 2048, "shadow_cascades": 2,
		"shadow_distance": 80.0, "ssao": false, "ssil": false, "glow": false,
		"volumetric_fog": false, "sdfgi": false, "lod_threshold": 4.0,
		"view_distance": 450.0, "vegetation_distance": 90.0,
	},
	Quality.MEDIUM: {
		"msaa": Viewport.MSAA_2X, "fxaa": false, "render_scale": 1.0,
		"shadow_atlas": 2048, "directional_shadow": 4096, "shadow_cascades": 2,
		"shadow_distance": 120.0, "ssao": true, "ssil": false, "glow": true,
		"volumetric_fog": false, "sdfgi": false, "lod_threshold": 2.0,
		"view_distance": 650.0, "vegetation_distance": 140.0,
	},
	Quality.HIGH: {
		"msaa": Viewport.MSAA_2X, "fxaa": false, "render_scale": 1.0,
		"shadow_atlas": 4096, "directional_shadow": 4096, "shadow_cascades": 4,
		"shadow_distance": 200.0, "ssao": true, "ssil": false, "glow": true,
		"volumetric_fog": true, "sdfgi": false, "lod_threshold": 1.0,
		"view_distance": 900.0, "vegetation_distance": 220.0,
	},
	Quality.ULTRA: {
		"msaa": Viewport.MSAA_4X, "fxaa": false, "render_scale": 1.0,
		"shadow_atlas": 8192, "directional_shadow": 8192, "shadow_cascades": 4,
		"shadow_distance": 300.0, "ssao": true, "ssil": true, "glow": true,
		"volumetric_fog": true, "sdfgi": false, "lod_threshold": 1.0,
		"view_distance": 1200.0, "vegetation_distance": 350.0,
	},
}

var quality: int = Quality.HIGH
## Multiplies the preset render scale (FSR 1.0 upscaling below 1.0).
var render_scale_override := 1.0
var fov := 75.0
## Degrees of rotation per pixel of mouse movement.
var mouse_sensitivity := 0.08
var invert_y := false
var fullscreen := false
var vsync := true
var head_bob := true
var show_fps := false
## Smooths motion between physics ticks on monitors above 60 Hz (M12).
## Off by default until tested by hand.
var physics_interpolation := false


func _ready() -> void:
	load_settings()
	apply()


func get_preset() -> Dictionary:
	return PRESETS[quality]


func effective_render_scale() -> float:
	return clampf(get_preset()["render_scale"] * render_scale_override, 0.5, 1.0)


## Pushes the current values to the engine and notifies listeners.
func apply() -> void:
	var preset := get_preset()
	var vp := get_viewport()
	# FXAA and FSR are unavailable on the Compatibility renderer; FSR needs Forward+.
	var method := RenderingServer.get_current_rendering_method()
	var is_forward_plus := method == "forward_plus"
	if vp:
		vp.msaa_3d = preset["msaa"]
		if method != "gl_compatibility":
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if preset["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
		var scale := effective_render_scale()
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 0.99 and is_forward_plus else Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = scale
		vp.positional_shadow_atlas_size = preset["shadow_atlas"]
		vp.mesh_lod_threshold = preset["lod_threshold"]
	RenderingServer.directional_shadow_atlas_set_size(preset["directional_shadow"], true)
	if is_inside_tree():
		get_tree().physics_interpolation = physics_interpolation
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	changed.emit()


func set_quality(value: int) -> void:
	quality = clampi(value, Quality.LOW, Quality.ULTRA)


func save_settings(path := SAVE_PATH) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality", quality)
	cfg.set_value("graphics", "render_scale_override", render_scale_override)
	cfg.set_value("graphics", "fullscreen", fullscreen)
	cfg.set_value("graphics", "vsync", vsync)
	cfg.set_value("graphics", "show_fps", show_fps)
	cfg.set_value("graphics", "physics_interpolation", physics_interpolation)
	cfg.set_value("camera", "fov", fov)
	cfg.set_value("camera", "head_bob", head_bob)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	return cfg.save(path)


func load_settings(path := SAVE_PATH) -> Error:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		return err
	set_quality(cfg.get_value("graphics", "quality", quality))
	render_scale_override = cfg.get_value("graphics", "render_scale_override", render_scale_override)
	fullscreen = cfg.get_value("graphics", "fullscreen", fullscreen)
	vsync = cfg.get_value("graphics", "vsync", vsync)
	show_fps = cfg.get_value("graphics", "show_fps", show_fps)
	physics_interpolation = cfg.get_value("graphics", "physics_interpolation", physics_interpolation)
	fov = clampf(cfg.get_value("camera", "fov", fov), 60.0, 100.0)
	head_bob = cfg.get_value("camera", "head_bob", head_bob)
	mouse_sensitivity = clampf(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity), 0.01, 0.5)
	invert_y = cfg.get_value("controls", "invert_y", invert_y)
	return OK


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		fullscreen = not fullscreen
		apply()
		save_settings()
