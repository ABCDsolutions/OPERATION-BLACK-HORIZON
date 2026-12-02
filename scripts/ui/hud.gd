class_name Hud
extends CanvasLayer
## Minimal HUD: centre dot, compass tape, stamina (only when not full),
## stance/pace indicator and an F3 debug overlay.

@export var player_path: NodePath

var player: PlayerController
var _compass: Control
var _stamina_bar: ProgressBar
var _stance_label: Label
var _debug_label: Label
var _crosshair: Control
var _debug_visible := false


func _ready() -> void:
	layer = 10
	player = get_node_or_null(player_path) as PlayerController
	if player == null:
		player = get_tree().get_first_node_in_group("player") as PlayerController
	_build()
	_debug_visible = GameSettings.show_fps


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(func() -> void:
		_crosshair.draw_circle(Vector2.ZERO, 2.0, Color(1, 1, 1, 0.75))
		_crosshair.draw_arc(Vector2.ZERO, 2.5, 0, TAU, 12, Color(0, 0, 0, 0.5), 1.0))
	root.add_child(_crosshair)

	_compass = CompassTape.new()
	_compass.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_compass.custom_minimum_size = Vector2(520, 44)
	_compass.position = Vector2(-260, 18)
	_compass.size = Vector2(520, 44)
	root.add_child(_compass)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.show_percentage = false
	_stamina_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_stamina_bar.position = Vector2(-120, -46)
	_stamina_bar.size = Vector2(240, 6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.85, 0.82, 0.7, 0.85)
	_stamina_bar.add_theme_stylebox_override("background", bg)
	_stamina_bar.add_theme_stylebox_override("fill", fg)
	root.add_child(_stamina_bar)

	_stance_label = _make_label(18, Color(0.9, 0.9, 0.85, 0.8))
	_stance_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_stance_label.position = Vector2(32, -64)
	root.add_child(_stance_label)

	_debug_label = _make_label(15, Color(0.7, 1.0, 0.7))
	_debug_label.position = Vector2(16, 16)
	root.add_child(_debug_label)


func _make_label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		_debug_visible = not _debug_visible


func _process(_delta: float) -> void:
	if player == null:
		return
	(_compass as CompassTape).heading = Compass.heading_of(player.camera)
	_compass.queue_redraw()

	var r := player.stamina.ratio()
	_stamina_bar.value = r * 100.0
	var target_alpha := 0.0 if r > 0.995 else 1.0
	_stamina_bar.modulate.a = move_toward(_stamina_bar.modulate.a, target_alpha, 0.05)
	_stamina_bar.self_modulate = Color(1, 0.45, 0.35) if player.stamina.is_exhausted else Color.WHITE

	var text: String = PlayerController.STANCE_NAMES[player.stance]
	if player.is_sprinting:
		text += " · CARRERA"
	elif player.walk_mode:
		text += " · PASO"
	_stance_label.text = text
	_crosshair.visible = not player.is_sprinting
	_crosshair.queue_redraw()

	_debug_label.visible = _debug_visible
	if _debug_visible:
		var p := player.global_position
		_debug_label.text = "FPS %d  (%.1f ms)\nRender: %s · Calidad: %s · Escala %.2f\nVel: %.2f m/s  Estamina: %d%%%s\nPos: %.1f, %.1f, %.1f  Rumbo: %03d°" % [
			Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
			RenderingServer.get_current_rendering_method(),
			GameSettings.QUALITY_NAMES[GameSettings.quality], GameSettings.effective_render_scale(),
			MovementMath.horizontal_speed(player.velocity), int(r * 100.0),
			" (AGOTADO)" if player.stamina.is_exhausted else "",
			p.x, p.y, p.z, int(Compass.heading_of(player.camera)),
		]


class CompassTape:
	extends Control
	## Horizontal compass strip centred on the current heading.
	var heading := 0.0
	var visible_degrees := 120.0

	func _draw() -> void:
		var w := size.x
		var cx := w * 0.5
		var px_per_deg := w / visible_degrees
		var font := get_theme_default_font()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.22))
		var start := int(floor((heading - visible_degrees * 0.5) / 5.0)) * 5
		var d := start
		while d <= heading + visible_degrees * 0.5:
			var x := cx + (d - heading) * px_per_deg
			var deg := posmod(d, 360)
			var edge_fade := 1.0 - absf(x - cx) / cx
			var col := Color(0.92, 0.9, 0.82, clampf(edge_fade * 1.4, 0.0, 0.9))
			if deg % 45 == 0:
				draw_line(Vector2(x, 0), Vector2(x, 12), col, 2.0)
				var s := Compass.cardinal(deg)
				var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, 16).x
				draw_string(font, Vector2(x - sw * 0.5, 32), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
			elif deg % 15 == 0:
				draw_line(Vector2(x, 0), Vector2(x, 8), col, 1.0)
				var n := str(deg)
				var nw := font.get_string_size(n, HORIZONTAL_ALIGNMENT_CENTER, -1, 11).x
				draw_string(font, Vector2(x - nw * 0.5, 28), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col * Color(1, 1, 1, 0.7))
			else:
				draw_line(Vector2(x, 0), Vector2(x, 4), col * Color(1, 1, 1, 0.6), 1.0)
			d += 5
		draw_line(Vector2(cx, 0), Vector2(cx, 16), Color(0.95, 0.75, 0.3), 2.0)
		var hs := "%03d" % (int(round(heading)) % 360)
		var hw := font.get_string_size(hs, HORIZONTAL_ALIGNMENT_CENTER, -1, 12).x
		draw_string(font, Vector2(cx - hw * 0.5, size.y + 12), hs, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.75, 0.3))
