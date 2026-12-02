class_name MissionScreens
extends CanvasLayer
## Briefing before a mission starts and the after-action report at the end.
## Both pause the game. Skipped when running headless or automated.

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const BASE := "res://scenes/ui/operations_base.tscn"

var manager: MissionManager
var _panel: PanelContainer
var _title: Label
var _body: Label
var _hint: Label
var _mode := ""


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	manager = get_tree().get_first_node_in_group("mission_manager") as MissionManager
	if manager == null:
		manager = get_parent().get_node_or_null("MissionManager") as MissionManager
	if manager:
		manager.started.connect(_on_started)
		manager.finished.connect(_on_finished)


static func interactive() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var a := DevAutomation.parse_args(OS.get_cmdline_user_args())
	return not (a.has("screenshot") or a.has("benchmark") or a.has("autoplay"))


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(760, 0)
	_panel.position = Vector2(-380, -300)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.06, 0.94)
	sb.border_color = Color(UiStyle.ACCENT, 0.7)
	sb.border_width_top = 2
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	_panel.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_panel.add_child(col)
	_title = UiStyle.label("", 30, UiStyle.ACCENT)
	col.add_child(_title)
	_body = UiStyle.label("", 17, UiStyle.TEXT)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(700, 0)
	col.add_child(_body)
	_hint = UiStyle.label("", 16, Color(1, 1, 1, 0.6))
	col.add_child(_hint)
	_panel.visible = false
	add_child(_panel)


func _on_started(m: MissionData) -> void:
	if not interactive():
		return
	_title.text = "BRIEFING · " + m.title
	var lines: PackedStringArray = ["Tipo: " + MissionData.TYPE_NAMES[m.type], "", m.briefing]
	if m.intel != "":
		lines.append_array(["", "Inteligencia: " + m.intel])
	lines.append_array(["", "Objetivos:"])
	for o in manager.state.visible_objectives():
		lines.append("  • %s%s" % [o.text, "" if o.primary else " (secundario)"])
	if manager.conditions:
		lines.append_array(["", "Condiciones: " + manager.conditions.describe()])
	lines.append_array(["", "Semilla: %d" % manager.seed_value])
	_body.text = "\n".join(lines)
	_hint.text = "[Intro] Comenzar"
	_show("briefing")


func _on_finished(report: MissionReport) -> void:
	if not interactive():
		return
	await get_tree().create_timer(2.5).timeout
	_title.text = "INFORME"
	_body.text = report.to_text()
	if BaseSession.in_operation:
		_hint.text = "[Intro] Volver a la base"
	else:
		_hint.text = "[Intro] Menú principal   ·   [R] Repetir (misma semilla)"
	_show("report")


func _show(mode: String) -> void:
	_mode = mode
	_panel.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _hide() -> void:
	_mode = ""
	_panel.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if _mode == "" or not (event is InputEventKey and event.pressed):
		return
	var key := (event as InputEventKey).keycode
	get_viewport().set_input_as_handled()
	if _mode == "briefing" and key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_hide()
	elif _mode == "report":
		if key in [KEY_ENTER, KEY_KP_ENTER]:
			get_tree().paused = false
			MissionManager.clear_requests()
			get_tree().change_scene_to_file(BASE if BaseSession.in_operation else MAIN_MENU)
		elif key == KEY_R and not BaseSession.in_operation:
			get_tree().paused = false
			MissionManager.request_restart()
			get_tree().reload_current_scene()
