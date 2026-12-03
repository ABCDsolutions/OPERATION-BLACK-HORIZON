extends Control
## Title screen. Also routes command-line automation (--range, --benchmark,
## --screenshot) straight into the test range.

const TEST_RANGE := "res://scenes/maps/test_range.tscn"

var _menu: VBoxContainer
var _settings: SettingsPanel


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	BaseSession.end_operation()
	if DevAutomation.wants_direct_launch():
		var map := DevAutomation.mission_from_args()
		get_tree().change_scene_to_file.call_deferred(map if map != "" else TEST_RANGE)
		return
	_build()


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.055, 0.06)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var horizon := ColorRect.new()
	horizon.color = Color(UiStyle.ACCENT, 0.5)
	horizon.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	horizon.offset_top = 120
	horizon.offset_bottom = 122
	add_child(horizon)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 140)
	margin.add_theme_constant_override("margin_top", 160)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	col.add_child(UiStyle.label("OPERATION", 28, UiStyle.TEXT))
	col.add_child(UiStyle.label("BLACK HORIZON", 64, UiStyle.ACCENT))
	col.add_child(UiStyle.label("Build de desarrollo %s" % ProjectSettings.get_setting("application/config/version"), 16, Color(1, 1, 1, 0.45)))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 40
	col.add_child(spacer)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 8)
	if BaseSession.current or BaseSession.has_save():
		_menu.add_child(UiStyle.button("Continuar campaña", _continue_campaign))
	_menu.add_child(UiStyle.button("Nueva campaña", _new_campaign))
	for f in DirAccess.get_files_at("res://resources/missions"):
		if f.ends_with(".tres"):
			var m := load("res://resources/missions/" + f) as MissionData
			if m:
				_menu.add_child(UiStyle.button("Misión rápida: " + m.title, _play_mission.bind(m)))
	_menu.add_child(UiStyle.button("Campo de pruebas (libre)", _play))
	_menu.add_child(UiStyle.button("Benchmark (40 s)", _benchmark))
	_menu.add_child(UiStyle.button("Configuración", _open_settings))
	_menu.add_child(UiStyle.button("Salir", func() -> void: get_tree().quit()))
	col.add_child(_menu)
	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.closed.connect(func() -> void:
		_settings.visible = false
		_menu.visible = true)
	col.add_child(_settings)
	(_menu.get_child(0) as Button).grab_focus()


const BASE := "res://scenes/ui/operations_base.tscn"
var _confirm_new := false


func _continue_campaign() -> void:
	if BaseSession.current == null and not BaseSession.load_saved():
		return
	get_tree().change_scene_to_file(BASE)


func _new_campaign() -> void:
	# Starting over replaces the saved campaign: ask with a second click.
	if (BaseSession.current or BaseSession.has_save()) and not _confirm_new:
		_confirm_new = true
		for b in _menu.get_children():
			if b is Button and (b as Button).text == "Nueva campaña":
				(b as Button).text = "¿Seguro? Se perderá la campaña actual (pulsa otra vez)"
		return
	BaseSession.current = BaseSession.new_campaign()
	BaseSession.current.save()
	get_tree().change_scene_to_file(BASE)


func _play() -> void:
	MissionManager.clear_requests()
	get_tree().change_scene_to_file(TEST_RANGE)


func _play_mission(m: MissionData) -> void:
	MissionManager.request(m)
	get_tree().change_scene_to_file(m.map)


func _benchmark() -> void:
	DevAutomation.benchmark_requested = true
	get_tree().change_scene_to_file(TEST_RANGE)


func _open_settings() -> void:
	_settings.refresh()
	_settings.visible = true
	_menu.visible = false
