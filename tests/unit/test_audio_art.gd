extends TestCase
## M11: gunshot propagation rules, ambience by conditions, audio buses,
## generated and CC0 textures, and that every asset file is registered.


func test_shot_propagation() -> void:
	var near := SpatialAudio.shot_params(40.0, false)
	assert_false(near.distant)
	assert_eq(near.volume_db, 0.0)
	var far := SpatialAudio.shot_params(300.0, false)
	assert_true(far.distant, "far shots use the distant sample")
	var walled := SpatialAudio.shot_params(40.0, true)
	assert_lt(walled.volume_db, -5.0, "a wall lowers it")
	assert_lt(walled.cutoff_hz, near.cutoff_hz, "and muffles it")


func test_ambience_follows_conditions() -> void:
	var day := SpatialAudio.ambient_layers(Conditions.make(11.0, Conditions.Weather.CLEAR))
	var night := SpatialAudio.ambient_layers(Conditions.make(23.0, Conditions.Weather.CLEAR))
	var rain := SpatialAudio.ambient_layers(Conditions.make(11.0, Conditions.Weather.RAIN))
	assert_true(day.has("amb_birds") and not day.has("amb_crickets"))
	assert_true(night.has("amb_crickets") and not night.has("amb_birds"))
	assert_true(rain.has("amb_rain") and not rain.has("amb_birds"))
	for layers: Dictionary in [day, night, rain]:
		assert_true(layers.has("amb_wind"), "wind always")
		for k: String in layers:
			assert_true(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % k), k)
			var s := load("res://assets/audio/sfx/%s.wav" % k) as AudioStreamWAV
			assert_eq(s.loop_mode, AudioStreamWAV.LOOP_FORWARD, k + " loops")


func test_audio_buses() -> void:
	for bus in ["SFX", "Interior", "Ambient"]:
		assert_true(AudioServer.get_bus_index(bus) > 0, "bus " + bus)
	assert_gt(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Interior")), 0, "interior reverb")


## Generated (M11) or CC0 (M11b, assets/textures/cc0) maps: all must repeat
## without a visible seam, since the valley projects them triplanar.
func test_textures_tile_seamlessly() -> void:
	for n in ["ground", "plaster", "stone", "concrete", "wood", "bark", "leaves"]:
		var cc0 := ResourceLoader.exists("res://assets/textures/cc0/%s_albedo.jpg" % n)
		var kinds := ["albedo", "normal", "roughness"] if cc0 else ["albedo", "normal"]
		for kind: String in kinds:
			var path := ("res://assets/textures/cc0/%s_%s.jpg" if cc0 else "res://assets/textures/%s_%s.png") % [n, kind]
			var img := (load(path) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			var w := img.get_width()
			assert_true(w in [512, 1024], "%s: %d px" % [path, w])
			# Wrap-around step (last column -> first) must look like any other step.
			var wrap := 0.0
			var inner := 0.0
			for y in range(0, img.get_height(), 8):
				wrap += _diff(img.get_pixel(w - 1, y), img.get_pixel(0, y))
				inner += _diff(img.get_pixel((w >> 1) - 1, y), img.get_pixel(w >> 1, y))
			assert_lt(wrap, inner * 3.0 + 0.5, "%s_%s tiles (wrap %.2f vs inner %.2f)" % [n, kind, wrap, inner])


func _diff(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


func test_every_asset_is_registered() -> void:
	var text := FileAccess.get_file_as_string("res://docs/ASSET_LICENSES.md")
	var patterns: Array[RegEx] = []
	var tick := RegEx.create_from_string("`([^`]+)`")
	for line in text.split("\n"):
		if not line.begins_with("|"):
			continue
		for m in tick.search_all(line):
			var p := m.get_string(1)
			if p.begins_with("assets/"):
				var rx := "^" + p.replace(".", "\\.").replace("*", "[^/]*") + "$"
				patterns.append(RegEx.create_from_string(rx))
	var missing: PackedStringArray = []
	for f in _files("res://assets"):
		var rel := f.trim_prefix("res://")
		var ok := false
		for rx in patterns:
			if rx.search(rel):
				ok = true
				break
		if not ok:
			missing.append(rel)
	assert_eq(missing.size(), 0, "unregistered assets: %s" % ", ".join(missing))


func _files(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for f in DirAccess.get_files_at(dir):
		if not (f.ends_with(".import") or f.ends_with(".uid")):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir + "/" + d))
	return out
