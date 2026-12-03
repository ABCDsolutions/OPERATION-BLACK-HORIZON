class_name DevAutomation
extends Node
## Development automation inside a map: rendering benchmark and screenshots.
##
## Command line (after "--"):
##   --range                  skip the main menu
##   --benchmark              fly the benchmark path, write JSON, quit
##   --preset=low|medium|high|ultra
##   --duration=<seconds>     benchmark length (default 40)
##   --screenshot=<file.png>  save a frame after warm-up and quit
##   --view=x,y,z,yaw,pitch   place the player before the screenshot
##   --frames=<n>             frames to wait before the screenshot (default 120)
##   --weapon=<id>            equip resources/weapons/<id>*.tres (screenshot)
##   --aim                    aim down sights (screenshot)
##   --ai-debug               show NPC debug labels (screenshot)
##   --mission=<id>           play resources/missions/<id>.tres (--seed=N to reproduce)
##   --map=<name>             play scenes/maps/<name>.tscn without a mission (e.g. --map=slice)

const PRESET_NAMES := {"low": 0, "medium": 1, "high": 2, "ultra": 3}
const WARMUP_SEC := 3.0

## Set by the main menu's Benchmark button.
static var benchmark_requested := false

@export var path_root: Node3D

var _args := {}
var _frame_times: PackedFloat32Array = []
var _elapsed := 0.0
var _duration := 40.0
var _running := false
var _from_cli := false
var _camera: Camera3D
var _points: Array[Vector3] = []
var _result_label: Label


static func parse_args(args: PackedStringArray) -> Dictionary:
	var out := {}
	for a in args:
		if not a.begins_with("--"):
			continue
		var kv := a.substr(2).split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else ""
	return out


static func wants_direct_launch() -> bool:
	var a := parse_args(OS.get_cmdline_user_args())
	return a.has("range") or a.has("benchmark") or a.has("screenshot") or a.has("mission") or a.has("map")


## Loads the mission named by --mission (and --seed) and requests it.
## Returns the map to load, or "" if there is none.
static func mission_from_args() -> String:
	var a := parse_args(OS.get_cmdline_user_args())
	if a.has("map"):
		return "res://scenes/maps/%s.tscn" % a["map"]
	if not a.has("mission"):
		return ""
	var m := load("res://resources/missions/%s.tres" % a["mission"]) as MissionData
	if m == null:
		push_error("Unknown mission: " + str(a["mission"]))
		return ""
	MissionManager.request(m, int(a.get("seed", "0")))
	return m.map


func _ready() -> void:
	_args = parse_args(OS.get_cmdline_user_args())
	if _args.has("preset") and PRESET_NAMES.has(_args["preset"]):
		GameSettings.set_quality(PRESET_NAMES[_args["preset"]])
		GameSettings.apply()
	if _args.has("benchmark") or benchmark_requested:
		_from_cli = _args.has("benchmark")
		benchmark_requested = false
		_start_benchmark.call_deferred()
	elif _args.has("screenshot"):
		_take_screenshot.call_deferred(_args["screenshot"])


func _start_benchmark() -> void:
	_duration = float(_args.get("duration", "40"))
	for child in path_root.get_children():
		if child is Node3D:
			_points.append((child as Node3D).global_position)
	if _points.size() < 2:
		push_error("Benchmark path needs at least two points")
		return
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	if player:
		player.input_enabled = false
		player.set_physics_process(false)
		player.set_process(false)
	_camera = Camera3D.new()
	_camera.fov = GameSettings.fov
	_camera.far = 1500.0
	add_child(_camera)
	_camera.make_current()
	_running = true
	print("BENCHMARK_START renderer=%s preset=%s adapter=%s" % [
		RenderingServer.get_current_rendering_method(),
		GameSettings.QUALITY_NAMES[GameSettings.quality],
		RenderingServer.get_video_adapter_name()])


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	var t := fposmod(_elapsed / _duration, 1.0) * (_points.size() - 1)
	var i := mini(int(t), _points.size() - 2)
	var pos := _points[i].lerp(_points[i + 1], t - i)
	var ahead := _points[mini(i + 1, _points.size() - 1)]
	_camera.global_position = pos
	if not pos.is_equal_approx(ahead):
		_camera.look_at(Vector3(ahead.x, pos.y - 0.3, ahead.z))
	if _elapsed > WARMUP_SEC:
		_frame_times.append(delta * 1000.0)
	if _elapsed >= _duration + WARMUP_SEC:
		_running = false
		_finish()


static func summarize(frame_ms: PackedFloat32Array) -> Dictionary:
	if frame_ms.is_empty():
		return {}
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var total := 0.0
	for f in sorted:
		total += f
	var avg_ms := total / sorted.size()
	var worst_count := maxi(1, sorted.size() / 100)
	var worst_total := 0.0
	for k in worst_count:
		worst_total += sorted[sorted.size() - 1 - k]
	return {
		"frames": sorted.size(),
		"avg_fps": 1000.0 / avg_ms,
		"avg_frame_ms": avg_ms,
		"one_percent_low_fps": 1000.0 / (worst_total / worst_count),
		"p99_frame_ms": sorted[int(sorted.size() * 0.99) - 1 if sorted.size() > 1 else 0],
		"max_frame_ms": sorted[sorted.size() - 1],
	}


func _finish() -> void:
	var result := summarize(_frame_times)
	result["renderer"] = RenderingServer.get_current_rendering_method()
	result["driver"] = RenderingServer.get_current_rendering_driver_name()
	result["adapter"] = RenderingServer.get_video_adapter_name()
	result["preset"] = GameSettings.QUALITY_NAMES[GameSettings.quality]
	result["render_scale"] = GameSettings.effective_render_scale()
	result["resolution"] = str(get_viewport().get_visible_rect().size)
	result["vsync"] = GameSettings.vsync
	result["timestamp"] = Time.get_datetime_string_from_system()
	var scene := get_tree().current_scene
	result["map"] = scene.scene_file_path.get_file().get_basename() if scene else ""
	var json := JSON.stringify(result)
	print("BENCHMARK_RESULT " + json)
	DirAccess.make_dir_recursive_absolute("user://benchmarks")
	var file_name := "user://benchmarks/%s_%s_%s_%s.json" % [
		Time.get_datetime_string_from_system().replace(":", "-"), result["map"], result["renderer"], result["preset"]]
	var f := FileAccess.open(file_name, FileAccess.WRITE)
	if f:
		f.store_string(json)
	if _from_cli:
		get_tree().quit()
		return
	_show_result(result)


func _show_result(r: Dictionary) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	_result_label = UiStyle.label("BENCHMARK  ·  %s / %s\nMedia: %.1f FPS   1%% bajo: %.1f FPS   p99: %.1f ms\n%s\n\nGuardado en user://benchmarks. Volviendo al menú…" % [
		r["renderer"], r["preset"], r["avg_fps"], r["one_percent_low_fps"], r["p99_frame_ms"], r["adapter"]], 22)
	_result_label.position = Vector2(60, 60)
	layer.add_child(_result_label)
	await get_tree().create_timer(8.0).timeout
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _take_screenshot(path: String) -> void:
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	if player and _args.has("view"):
		var v := (_args["view"] as String).split_floats(",")
		if v.size() >= 5:
			player.global_position = Vector3(v[0], v[1], v[2])
			player.rotation.y = deg_to_rad(-v[3])
			player.look(Vector2(0, -v[4]))
	if player and player.equipment:
		player.input_enabled = false
		if _args.has("weapon"):
			for f in DirAccess.get_files_at("res://resources/weapons"):
				if f.begins_with(_args["weapon"]) and f.ends_with(".tres"):
					player.equipment.give_weapon(load("res://resources/weapons/" + f), 4)
		player.intent.aim = _args.has("aim")
	NpcAgent.debug_visible = _args.has("ai-debug")
	for i in int(_args.get("frames", "120")):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("SCREENSHOT %s -> %s" % [path, error_string(err)])
	get_tree().quit()
