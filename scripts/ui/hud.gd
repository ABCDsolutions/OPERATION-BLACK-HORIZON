class_name Hud
extends CanvasLayer
## HUD: centre dot, compass tape, graphic vitals (stance, health, body damage,
## stamina, bleeding) and ammunition widgets, hit marker, damage direction and an
## F3 debug overlay. Text sits on dark,
## translucent panels with an outline so it reads over a bright sky (A11).

@export var player_path: NodePath

var player: PlayerController
var _compass: Control
var _stamina_bar: ProgressBar
var _debug_label: Label
var _crosshair: Control
var _red_dot: Control
var _debug_visible := false
var _message_label: Label
var _prompt_label: Label
var _status_label: Label
var _vignette: ColorRect
var _death_label: Label
var _scope: Control
var _squad_label: Label
var _wheel: OrderWheel
var squad: Squad
var mission: MissionManager
var _objectives_label: Label
var _message_time := 0.0
var _hurt := 0.0
var _last_health := 100.0
## Label -> PanelContainer that frames it (hidden while the label is empty).
var _panels := {}
var _vitals: W.Vitals
var _ammo: W.Ammo
var _hit_marker: W.HitMarker
var _damage_dir: W.DamageDirection

const W := preload("res://scripts/ui/hud_widgets.gd")
const PANEL_BG := Color(0.04, 0.05, 0.06, 0.62)
const ACCENT := Color(0.86, 0.72, 0.36)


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
	_red_dot = Control.new()
	_red_dot.set_anchors_preset(Control.PRESET_CENTER)
	_red_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_red_dot.visible = false
	_red_dot.draw.connect(func() -> void:
		_red_dot.draw_circle(Vector2.ZERO, 3.0, Color(1.0, 0.25, 0.15, 0.35))
		_red_dot.draw_circle(Vector2.ZERO, 1.6, Color(1.0, 0.2, 0.1, 0.95)))
	root.add_child(_red_dot)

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

	_vitals = W.Vitals.new()
	_vitals.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_vitals.position = Vector2(28, -28 - _vitals.size.y)
	root.add_child(_vitals)
	_ammo = W.Ammo.new()
	_ammo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo.position = Vector2(-28 - _ammo.size.x, -28 - _ammo.size.y)
	root.add_child(_ammo)
	_hit_marker = W.HitMarker.new()
	_hit_marker.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(_hit_marker)
	_damage_dir = W.DamageDirection.new()
	_damage_dir.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(_damage_dir)

	_debug_label = _make_label(16, Color(0.7, 1.0, 0.7))
	_panel(root, _debug_label, Control.PRESET_CENTER_TOP, Vector2(-330, 92), false, false)


	_prompt_label = _make_label(21, Color(1, 1, 1))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel(root, _prompt_label, Control.PRESET_CENTER, Vector2(0, 48), false, false, true)

	_message_label = _make_label(21, Color(0.97, 0.93, 0.8))
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel(root, _message_label, Control.PRESET_CENTER_BOTTOM, Vector2(0, -150), false, true, true)

	_status_label = _make_label(20, Color(1.0, 0.5, 0.4))
	_panel(root, _status_label, Control.PRESET_BOTTOM_LEFT, Vector2(32, -150), false, true)

	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = VIGNETTE_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	_vignette.material = sm
	root.add_child(_vignette)
	root.move_child(_vignette, 0)

	_scope = Control.new()
	_scope.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scope.visible = false
	_scope.draw.connect(_draw_scope)
	root.add_child(_scope)
	root.move_child(_scope, 1)

	_death_label = _make_label(40, Color(0.9, 0.3, 0.25))
	_death_label.set_anchors_preset(Control.PRESET_CENTER)
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.position = Vector2(-400, -60)
	_death_label.size = Vector2(800, 120)
	_death_label.text = "HAS CAÍDO\n[Esc] Reiniciar"
	_death_label.visible = false
	root.add_child(_death_label)

	_squad_label = _make_label(18, Color(0.8, 0.92, 1.0))
	_panel(root, _squad_label, Control.PRESET_TOP_RIGHT, Vector2(-24, 24), true, false)

	_wheel = OrderWheel.new()
	_wheel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.visible = false
	root.add_child(_wheel)

	_objectives_label = _make_label(19, Color(0.97, 0.94, 0.84))
	_panel(root, _objectives_label, Control.PRESET_TOP_LEFT, Vector2(24, 24), false, false)
	_connect_mission.call_deferred()

	if player:
		squad = player.get_node_or_null("Squad") as Squad
	if squad:
		squad.callout.connect(func(who: String, text: String) -> void:
			show_message("%s: %s" % [who, text])
			_radio_click())
		squad.changed.connect(func() -> void:
			if not squad.members.is_empty():
				show_message("Escuadra: " + squad.summary()))

	if player and player.equipment:
		player.equipment.message.connect(show_message)
		player.equipment.player_died.connect(func() -> void: _death_label.visible = true)


## Magnified optic: dark surround, thin reticle with a stadia post.
func _draw_scope() -> void:
	var sz := _scope.size
	var c := sz * 0.5
	var r := sz.y * 0.44
	var black := Color(0.02, 0.02, 0.02)
	# Surround: big ring + side panels.
	_scope.draw_arc(c, r + sz.x * 0.5, 0.0, TAU, 96, black, sz.x, true)
	_scope.draw_rect(Rect2(0, 0, c.x - r, sz.y), black)
	_scope.draw_rect(Rect2(c.x + r, 0, sz.x - c.x - r, sz.y), black)
	_scope.draw_arc(c, r, 0.0, TAU, 96, Color(0, 0, 0, 0.8), 6.0, true)
	var line := Color(0.05, 0.05, 0.05, 0.9)
	_scope.draw_line(Vector2(c.x - r, c.y), Vector2(c.x - 18, c.y), line, 2.0)
	_scope.draw_line(Vector2(c.x + 18, c.y), Vector2(c.x + r, c.y), line, 2.0)
	_scope.draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y - 18), line, 2.0)
	_scope.draw_line(Vector2(c.x, c.y + 18), Vector2(c.x, c.y + r), line, 5.0)
	_scope.draw_circle(c, 1.5, Color(0.8, 0.1, 0.05))
	# Holdover marks every ~100 m below the centre (approximate).
	for k in range(1, 4):
		var y := c.y + 18 + k * 22
		_scope.draw_line(Vector2(c.x - 10, y), Vector2(c.x + 10, y), line, 1.5)


var _radio: AudioStreamPlayer


## Squelch before radio traffic (M11).
func _radio_click() -> void:
	if _radio == null:
		_radio = AudioStreamPlayer.new()
		_radio.stream = preload("res://assets/audio/sfx/radio.wav")
		_radio.volume_db = -6.0
		add_child(_radio)
	_radio.play()


func show_message(text: String) -> void:
	_message_label.text = text
	_message_time = 2.5


## Frames [param label] in a dark panel anchored at [param preset] with offset [param pos]; it grows
## left/up when [param grow_left]/[param grow_up], and stays centred on pos when [param centred].
func _panel(root: Control, label: Label, preset: Control.LayoutPreset, pos: Vector2, grow_left: bool, grow_up: bool, centred := false) -> void:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	if not centred:
		if grow_left:
			sb.border_width_right = 3
		else:
			sb.border_width_left = 3
		sb.border_color = Color(ACCENT, 0.85)
	pc.add_theme_stylebox_override("panel", sb)
	pc.set_anchors_preset(preset)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH if centred else (Control.GROW_DIRECTION_BEGIN if grow_left else Control.GROW_DIRECTION_END)
	pc.grow_vertical = Control.GROW_DIRECTION_BEGIN if grow_up else Control.GROW_DIRECTION_END
	pc.position = pos
	pc.add_child(label)
	root.add_child(pc)
	_panels[label] = [pc, preset, pos, grow_left, grow_up, centred]


## Keeps a panel's anchor corner fixed while its size follows the text.
func _place_panel(pc: Control, pos: Vector2, grow_left: bool, grow_up: bool, centred: bool) -> void:
	var o := pos
	if centred:
		o.x -= pc.size.x * 0.5
	elif grow_left:
		o.x -= pc.size.x
	if grow_up:
		o.y -= pc.size.y
	pc.offset_left = o.x
	pc.offset_top = o.y
	pc.offset_right = o.x + pc.size.x
	pc.offset_bottom = o.y + pc.size.y


func _sync_panels() -> void:
	for l: Label in _panels:
		var e: Array = _panels[l]
		var pc: Control = e[0]
		pc.visible = l.visible and l.text != "" and l.modulate.a > 0.01
		pc.modulate.a = l.modulate.a
		if pc.visible:
			pc.size = pc.get_combined_minimum_size()
			_place_panel(pc, e[2], e[3], e[4], e[5])


func _make_label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		_debug_visible = not _debug_visible
	elif event.is_action_pressed("toggle_ai_debug"):
		NpcAgent.debug_visible = not NpcAgent.debug_visible
	elif squad and event.is_action_pressed("orders") and not squad.alive_members().is_empty():
		_wheel.open()
	elif _wheel.visible and event.is_action_released("orders"):
		var choice := _wheel.close()
		if choice >= 0:
			squad.order_from_wheel(choice)
	elif _wheel.visible and event is InputEventMouseMotion:
		# The wheel takes the mouse: no looking around while choosing.
		_wheel.move_pointer((event as InputEventMouseMotion).relative)
		get_viewport().set_input_as_handled()


const VIGNETTE_SHADER := """
shader_type canvas_item;
uniform float hurt = 0.0;
uniform float low = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV - 0.5;
	float edge = length(p * vec2(1.0, 0.75)) * 1.4;
	// Blotchy blood creeping in from the edges, further with more damage.
	float n = vnoise(UV * 7.0) * 0.6 + vnoise(UV * 19.0) * 0.4;
	float amount = clamp(hurt + low * 0.6, 0.0, 1.0);
	float reach = mix(0.98, 0.55, amount);
	float blood = smoothstep(reach, reach + 0.2, edge + (n - 0.5) * 0.35);
	float pulse = low * (0.5 + 0.5 * sin(TIME * 4.0));
	vec3 col = mix(vec3(0.38, 0.0, 0.0), vec3(0.18, 0.0, 0.0), n);
	COLOR = vec4(col, blood * clamp(amount * 0.8 + pulse * 0.15, 0.0, 0.78));
}
"""


func _process(delta: float) -> void:
	if player == null:
		return
	_update_combat_hud(delta)
	(_compass as CompassTape).heading = Compass.heading_of(player.camera)
	(_compass as CompassTape).marker = mission.objective_heading() if mission else NAN
	_compass.queue_redraw()

	var r := player.stamina.ratio()
	_stamina_bar.value = r * 100.0
	var target_alpha := 0.0 if r > 0.995 else 1.0
	_stamina_bar.modulate.a = move_toward(_stamina_bar.modulate.a, target_alpha, 0.05)
	_stamina_bar.self_modulate = Color(1, 0.45, 0.35) if player.stamina.is_exhausted else Color.WHITE

	_vitals.stance = player.stance
	_vitals.sprinting = player.is_sprinting
	_vitals.stamina = r
	_vitals.exhausted = player.stamina.is_exhausted
	_vitals.tick(delta)
	_ammo.tick(delta)
	_hit_marker.tick(delta)
	_damage_dir.tick(delta, player.camera)
	_crosshair.queue_redraw()
	_update_squad_label()
	_sync_panels()

	_debug_label.visible = _debug_visible
	if _debug_visible:
		var p := player.global_position
		_debug_label.text = "FPS %d  (%.1f ms)\nRender: %s · Calidad: %s · Escala %.2f\nVel: %.2f m/s  Estamina: %d%%%s\nPos: %.1f, %.1f, %.1f  Rumbo: %03d°\nSalud: %.0f  Sangrado: %.1f/s  Carga: %.1f kg  Dispersión: %.2f°" % [
			Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
			RenderingServer.get_current_rendering_method(),
			GameSettings.QUALITY_NAMES[GameSettings.quality], GameSettings.effective_render_scale(),
			MovementMath.horizontal_speed(player.velocity), int(r * 100.0),
			" (AGOTADO)" if player.stamina.is_exhausted else "",
			p.x, p.y, p.z, int(Compass.heading_of(player.camera)),
			player.equipment.health.health if player.equipment and player.equipment.health else 0.0,
			player.equipment.health.bleed_rate if player.equipment and player.equipment.health else 0.0,
			player.config.load_kg,
			player.equipment.current_spread() if player.equipment and player.equipment.weapon else 0.0,
		]


func _on_player_attacked(source: Node, hit_position: Vector3, direction: Vector3) -> void:
	var from := -direction
	if source is Node3D:
		from = (source as Node3D).global_position - player.global_position
	_damage_dir.add(from)
	if hit_position.y > player.global_position.y + 1.45:
		_vitals.head_hit = 1.0
	else:
		_vitals.torso_hit = 1.0


func _connect_mission() -> void:
	mission = get_tree().get_first_node_in_group("mission_manager") as MissionManager
	if mission == null:
		return
	mission.objectives_changed.connect(_refresh_objectives)
	mission.message.connect(func(text: String) -> void:
		show_message(text)
		_radio_click()
		_message_time = 4.5)
	_refresh_objectives()


func _refresh_objectives() -> void:
	if mission == null or mission.state == null:
		_objectives_label.text = ""
		return
	var lines: PackedStringArray = ["OBJETIVOS"]
	for o in mission.state.visible_objectives():
		var st: int = mission.state.status[o.id]
		var mark := "✔" if st == MissionState.Status.DONE else ("✘" if st == MissionState.Status.FAILED else "▸")
		var extra := ""
		if o.kind == ObjectiveData.Kind.ELIMINATE and st == MissionState.Status.ACTIVE:
			extra = " (%d)" % mission.remaining_targets(o)
		lines.append("%s %s%s%s" % [mark, o.text, extra, "" if o.primary else " (sec.)"])
	_objectives_label.text = "\n".join(lines)


func _update_squad_label() -> void:
	if squad == null or squad.members.is_empty():
		_squad_label.visible = false
		return
	_squad_label.visible = true
	var lines: PackedStringArray = [squad.summary() + "  [V] órdenes"]
	for m in squad.members:
		if not is_instance_valid(m):
			continue
		var state := "BAJA" if m.is_dead else ("herido" if m.health.ratio() < 0.6 or m.health.is_bleeding() else "ok")
		lines.append("%s · %s · %s" % [m.identity.callsign, state, m.brain.current_name()])
	_squad_label.text = "\n".join(lines)


func _update_combat_hud(delta: float) -> void:
	_message_time -= delta
	_message_label.modulate.a = clampf(_message_time, 0.0, 1.0)
	var eq := player.equipment
	if eq == null:
		return
	_ammo.visible = eq.weapon != null
	if eq.weapon:
		var st := eq.weapon.state
		var d := eq.weapon.data
		_ammo.weapon_name = d.display_name
		_ammo.rounds = st.rounds_in_mag
		_ammo.capacity = d.magazine_size
		_ammo.chambered = st.chambered
		_ammo.magazines = eq.inventory.magazine_count(d.ammo_type)
		_ammo.mode = st.fire_mode()
		_ammo.modes = Array(d.fire_modes)
		var total := d.reload_empty_time if st.rounds_in_mag == 0 else d.reload_time
		_ammo.reloading = (1.0 - st.reload_left / maxf(total, 0.01)) if st.is_reloading else 0.0
	if not eq.hit_confirmed.is_connected(_hit_marker.show_hit):
		eq.hit_confirmed.connect(_hit_marker.show_hit)
	if eq.health and not eq.health.attacked.is_connected(_on_player_attacked):
		eq.health.attacked.connect(_on_player_attacked)
	_prompt_label.text = eq.interaction_prompt()
	var scoped := eq.weapon != null and eq.weapon.is_scoped() and player.alive
	if scoped != _scope.visible:
		_scope.visible = scoped
		_scope.queue_redraw()
	var hp := eq.health
	if hp:
		if hp.health < _last_health - 0.5:
			_hurt = minf(_hurt + (_last_health - hp.health) / 60.0, 1.0)
		_last_health = hp.health
		_hurt = move_toward(_hurt, 0.0, delta * 0.8)
		var low := clampf(1.0 - hp.ratio() / 0.5, 0.0, 1.0)
		(_vignette.material as ShaderMaterial).set_shader_parameter("hurt", _hurt)
		(_vignette.material as ShaderMaterial).set_shader_parameter("low", low)
		_vitals.health = hp.ratio()
		_vitals.bleeding = hp.bleed_rate
		_vitals.arms = hp.injury[HealthComponent.Zone.ARMS]
		_vitals.legs = hp.injury[HealthComponent.Zone.LEGS]
		_vitals.bandaging = (1.0 - eq.bandage_left / maxf(hp.bandage_time, 0.01)) if eq.bandage_left > 0.0 else 0.0
		_status_label.text = ("Sin vendas" if hp.is_bleeding() and eq.inventory.bandages == 0 else "")
	_crosshair.visible = not player.is_sprinting and not eq.is_aiming and player.alive
	_red_dot.visible = eq.weapon != null and eq.weapon.shows_red_dot() and player.alive
	_compass.visible = not scoped


class CompassTape:
	extends Control
	## Horizontal compass strip centred on the current heading.
	var heading := 0.0
	var visible_degrees := 120.0
	## Bearing of the current objective (NAN = none).
	var marker := NAN

	func _draw() -> void:
		var w := size.x
		var cx := w * 0.5
		var px_per_deg := w / visible_degrees
		var font := get_theme_default_font()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.05, 0.5))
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
				var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, 18).x
				draw_string_outline(font, Vector2(x - sw * 0.5, 34), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 3, Color(0, 0, 0, col.a * 0.8))
				draw_string(font, Vector2(x - sw * 0.5, 34), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
			elif deg % 15 == 0:
				draw_line(Vector2(x, 0), Vector2(x, 8), col, 1.0)
				var n := str(deg)
				var nw := font.get_string_size(n, HORIZONTAL_ALIGNMENT_CENTER, -1, 13).x
				draw_string(font, Vector2(x - nw * 0.5, 30), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col * Color(1, 1, 1, 0.8))
			else:
				draw_line(Vector2(x, 0), Vector2(x, 4), col * Color(1, 1, 1, 0.6), 1.0)
			d += 5
		if not is_nan(marker):
			var off := wrapf(marker - heading, -180.0, 180.0)
			var mx := clampf(cx + off * px_per_deg, 6.0, w - 6.0)
			var mc := Color(0.4, 0.85, 1.0, 0.95)
			draw_colored_polygon(PackedVector2Array([Vector2(mx - 6, size.y), Vector2(mx + 6, size.y), Vector2(mx, size.y - 9)]), mc)
		draw_line(Vector2(cx, 0), Vector2(cx, 16), Color(0.95, 0.75, 0.3), 2.0)
		var hs := "%03d" % (int(round(heading)) % 360)
		var hw := font.get_string_size(hs, HORIZONTAL_ALIGNMENT_CENTER, -1, 15).x
		draw_string_outline(font, Vector2(cx - hw * 0.5, size.y + 16), hs, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 3, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(cx - hw * 0.5, size.y + 16), hs, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.75, 0.3))
