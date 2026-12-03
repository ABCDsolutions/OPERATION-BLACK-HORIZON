extends TestCase

const TMP := "user://test_settings.cfg"


func test_all_actions_registered() -> void:
	for action: String in InputBindings.DEFAULT_BINDINGS:
		assert_true(InputMap.has_action(action), "missing action " + action)
		assert_gt(InputMap.action_get_events(action).size(), 0, "no events for " + action)


func test_presets_have_same_keys() -> void:
	var keys := (GameSettings.PRESETS[GameSettings.Quality.HIGH] as Dictionary).keys()
	keys.sort()
	for q in GameSettings.PRESETS:
		var k := (GameSettings.PRESETS[q] as Dictionary).keys()
		k.sort()
		assert_eq(k, keys, "preset %d keys" % q)


func test_presets_scale_up() -> void:
	var low: Dictionary = GameSettings.PRESETS[GameSettings.Quality.LOW]
	var ultra: Dictionary = GameSettings.PRESETS[GameSettings.Quality.ULTRA]
	assert_true(low["render_scale"] <= ultra["render_scale"])
	assert_true(low["shadow_distance"] < ultra["shadow_distance"])
	assert_true(low["view_distance"] < ultra["view_distance"], "view distance grows")
	assert_true(low["vegetation_distance"] < ultra["vegetation_distance"], "vegetation fades later")


func test_save_load_roundtrip() -> void:
	var gs: Node = GameSettings
	var saved := [gs.quality, gs.fov, gs.mouse_sensitivity, gs.invert_y, gs.physics_interpolation]
	gs.physics_interpolation = true
	gs.set_quality(GameSettings.Quality.LOW)
	gs.fov = 88.0
	gs.mouse_sensitivity = 0.123
	gs.invert_y = true
	assert_eq(gs.save_settings(TMP), OK)
	gs.set_quality(GameSettings.Quality.ULTRA)
	gs.fov = 70.0
	gs.mouse_sensitivity = 0.05
	gs.invert_y = false
	gs.physics_interpolation = false
	assert_eq(gs.load_settings(TMP), OK)
	assert_true(gs.physics_interpolation, "physics interpolation persisted")
	assert_eq(gs.quality, GameSettings.Quality.LOW)
	assert_almost(gs.fov, 88.0)
	assert_almost(gs.mouse_sensitivity, 0.123)
	assert_true(gs.invert_y)
	gs.quality = saved[0]
	gs.fov = saved[1]
	gs.mouse_sensitivity = saved[2]
	gs.invert_y = saved[3]
	gs.physics_interpolation = saved[4]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))


func test_apply_sets_viewport() -> void:
	var gs: Node = GameSettings
	var saved: int = gs.quality
	gs.set_quality(GameSettings.Quality.ULTRA)
	gs.apply()
	assert_eq(tree.root.msaa_3d, Viewport.MSAA_4X)
	gs.set_quality(GameSettings.Quality.LOW)
	gs.apply()
	assert_eq(tree.root.msaa_3d, Viewport.MSAA_DISABLED)
	assert_true(tree.root.scaling_3d_scale < 1.0, "low preset upscales")
	gs.set_quality(saved)
	gs.apply()


func test_benchmark_summary() -> void:
	var frames := PackedFloat32Array()
	for i in 99:
		frames.append(10.0)
	frames.append(50.0)
	var s := DevAutomation.summarize(frames)
	assert_eq(s["frames"], 100)
	assert_almost(s["avg_frame_ms"], 10.4, 0.001)
	assert_almost(s["one_percent_low_fps"], 20.0, 0.001)
	assert_almost(s["max_frame_ms"], 50.0)


func test_cli_args_parse() -> void:
	var a := DevAutomation.parse_args(PackedStringArray(["--benchmark", "--preset=low", "x", "--view=1,2,3,4,5"]))
	assert_true(a.has("benchmark"))
	assert_eq(a["preset"], "low")
	assert_eq(a["view"], "1,2,3,4,5")
	assert_false(a.has("x"))
