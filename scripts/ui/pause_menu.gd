class_name PauseMenu
extends CanvasLayer
## Esc pauses the game. Runs while the tree is paused.

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"

var _dim: ColorRect
var _menu: VBoxContainer
var _settings: SettingsPanel


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(center)
	var stack := VBoxContainer.new()
	center.add_child(stack)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 8)
	_menu.add_child(UiStyle.label("PAUSA", 30, UiStyle.ACCENT))
	_menu.add_child(UiStyle.button("Continuar", resume))
	_menu.add_child(UiStyle.button("Configuración", _open_settings))
	_menu.add_child(UiStyle.button("Reiniciar", _restart))
	_menu.add_child(UiStyle.button("Menú principal", _to_main_menu))
	_menu.add_child(UiStyle.button("Salir al escritorio", func() -> void: get_tree().quit()))
	stack.add_child(_menu)

	_settings = SettingsPanel.new()
	_settings.closed.connect(_close_settings)
	_settings.visible = false
	stack.add_child(_settings)
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _settings.visible:
			_close_settings()
		elif is_open():
			resume()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	_dim.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func resume() -> void:
	_dim.visible = false
	_close_settings()
	get_tree().paused = false
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	if player and player.input_enabled:
		player.capture_mouse(true)


func _open_settings() -> void:
	_settings.refresh()
	_settings.visible = true
	_menu.visible = false


func _close_settings() -> void:
	_settings.visible = false
	_menu.visible = true


func _restart() -> void:
	get_tree().paused = false
	MissionManager.request_restart()
	get_tree().reload_current_scene()


func _to_main_menu() -> void:
	get_tree().paused = false
	MissionManager.clear_requests()
	BaseSession.end_operation()
	get_tree().change_scene_to_file(MAIN_MENU)
