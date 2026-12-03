class_name SettingsPanel
extends PanelContainer
## Graphics/controls settings. Edits GameSettings, applies and saves.

signal closed

var _quality: OptionButton
var _scale: HSlider
var _fov: HSlider
var _sens: HSlider
var _checks := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.panel_box())
	custom_minimum_size = Vector2(560, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	v.add_child(UiStyle.label("CONFIGURACIÓN", 26, UiStyle.ACCENT))

	_quality = OptionButton.new()
	for n: String in GameSettings.QUALITY_NAMES:
		_quality.add_item(n)
	_row(v, "Calidad gráfica", _quality)
	_scale = _slider(0.5, 1.0, 0.05)
	_row(v, "Escala de render (FSR)", _scale)
	_fov = _slider(60, 100, 1)
	_row(v, "Campo de visión", _fov)
	_sens = _slider(0.02, 0.3, 0.005)
	_row(v, "Sensibilidad del ratón", _sens)
	for key: String in ["fullscreen", "vsync", "head_bob", "invert_y", "show_fps", "physics_interpolation"]:
		var cb := CheckBox.new()
		_checks[key] = cb
		_row(v, {
			"fullscreen": "Pantalla completa", "vsync": "Sincronización vertical",
			"head_bob": "Balanceo de cámara", "invert_y": "Invertir eje Y",
			"show_fps": "Mostrar diagnóstico (F3)",
			"physics_interpolation": "Interpolación de física (experimental, >60 Hz)",
		}[key], cb)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	var apply_btn := UiStyle.button("Aplicar", _on_apply)
	apply_btn.custom_minimum_size.x = 200
	var close_btn := UiStyle.button("Volver", func() -> void: closed.emit())
	close_btn.custom_minimum_size.x = 200
	buttons.add_child(apply_btn)
	buttons.add_child(close_btn)
	v.add_child(buttons)
	refresh()


func _slider(lo: float, hi: float, step: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(240, 24)
	return s


func _row(parent: Control, text: String, control: Control) -> void:
	var h := HBoxContainer.new()
	var l := UiStyle.label(text, 17)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(control)
	parent.add_child(h)


func refresh() -> void:
	_quality.select(GameSettings.quality)
	_scale.value = GameSettings.render_scale_override
	_fov.value = GameSettings.fov
	_sens.value = GameSettings.mouse_sensitivity
	for key: String in _checks:
		(_checks[key] as CheckBox).button_pressed = GameSettings.get(key)


func _on_apply() -> void:
	GameSettings.set_quality(_quality.selected)
	GameSettings.render_scale_override = _scale.value
	GameSettings.fov = _fov.value
	GameSettings.mouse_sensitivity = _sens.value
	for key: String in _checks:
		GameSettings.set(key, (_checks[key] as CheckBox).button_pressed)
	GameSettings.apply()
	GameSettings.save_settings()
