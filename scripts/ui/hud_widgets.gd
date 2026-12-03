extends RefCounted
## Graphic HUD widgets drawn with vector primitives (no text-only indicators):
## stance silhouette, health with a body-damage doll, ammunition with rounds and
## magazines, hit marker and damage direction. Only Hud uses them.

const INK := Color(0.93, 0.92, 0.86)
const DIM := Color(0.93, 0.92, 0.86, 0.28)
const BACK := Color(0.03, 0.04, 0.05, 0.55)
const WARN := Color(0.95, 0.68, 0.25)
const DANGER := Color(0.92, 0.22, 0.18)
const ACCENT := Color(0.86, 0.72, 0.36)


class Widget:
	extends Control

	func _font() -> Font:
		return ThemeDB.fallback_font

	func _panel(rect: Rect2) -> void:
		draw_rect(rect, BACK)
		draw_rect(Rect2(rect.position, Vector2(3, rect.size.y)), ACCENT)


## Bottom-left: stance figure, body doll, health and stamina bars, bleeding drop.
class Vitals:
	extends Widget

	var stance := 0
	var sprinting := false
	var health := 1.0
	var stamina := 1.0
	var exhausted := false
	var bleeding := 0.0
	var arms := 0.0
	var legs := 0.0
	var head_hit := 0.0
	var torso_hit := 0.0
	var bandaging := 0.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(330, 112)
		size = custom_minimum_size

	func tick(delta: float) -> void:
		_t += delta
		head_hit = move_toward(head_hit, 0.0, delta * 1.5)
		torso_hit = move_toward(torso_hit, 0.0, delta * 1.5)
		queue_redraw()

	func _draw() -> void:
		_panel(Rect2(Vector2.ZERO, size))
		_draw_stance(Vector2(46, 58))
		_draw_doll(Vector2(112, 58))
		# Health bar: 10 segments.
		var x0 := 156.0
		var w := 160.0
		var col := INK if health > 0.5 else (WARN if health > 0.25 else DANGER)
		if health <= 0.25:
			col.a = 0.6 + 0.4 * absf(sin(_t * 5.0))
		var seg := w / 10.0
		for i in 10:
			var fill := clampf(health * 10.0 - i, 0.0, 1.0)
			var r := Rect2(x0 + i * seg, 40, seg - 3, 18)
			draw_rect(r, DIM)
			if fill > 0.0:
				draw_rect(Rect2(r.position, Vector2(r.size.x * fill, r.size.y)), col)
		draw_string(_font(), Vector2(x0, 32), "%d" % roundi(health * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
		# Stamina: thin bar under health.
		draw_rect(Rect2(x0, 66, w - 3, 5), DIM)
		draw_rect(Rect2(x0, 66, (w - 3) * stamina, 5), DANGER if exhausted else Color(0.75, 0.85, 0.7))
		# Bleeding drop and bandage progress.
		if bleeding > 0.0:
			var a := 0.55 + 0.45 * absf(sin(_t * (3.0 + bleeding)))
			_drop(Vector2(x0 + 112, 22), 11.0, Color(DANGER, a))
			if bleeding >= 1.0:
				_drop(Vector2(x0 + 132, 22), 8.0, Color(DANGER, a))
			draw_string(_font(), Vector2(x0 + 40, 96), "[H] VENDAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(DANGER, a))
		if bandaging > 0.0:
			draw_arc(Vector2(x0 + 140, 92), 9, -PI / 2, -PI / 2 + TAU * bandaging, 24, INK, 3.0)

	func _drop(c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		pts.append(c + Vector2(0, -r * 1.6))
		for i in 13:
			var a := -PI * 0.15 + PI * 1.3 * i / 12.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, col)

	## Stance silhouette: standing, crouched or prone figure; leaning forward when sprinting.
	func _draw_stance(c: Vector2) -> void:
		var col := INK
		var lw := 5.0
		match stance:
			0:
				var lean := 6.0 if sprinting else 0.0
				draw_circle(c + Vector2(lean, -36), 7, col)
				draw_line(c + Vector2(lean * 0.8, -27), c + Vector2(0, 2), col, lw)  # torso
				draw_line(c + Vector2(0, 2), c + Vector2(-8 if sprinting else -5, 36), col, lw)
				draw_line(c + Vector2(0, 2), c + Vector2(10 if sprinting else 5, 36), col, lw)
				draw_line(c + Vector2(lean * 0.7, -20), c + Vector2(14 + lean, -10), col, lw - 1)  # arms on rifle
				draw_line(c + Vector2(6 + lean, -14), c + Vector2(26 + lean, -16), col, 3.0)  # rifle
			1:
				draw_circle(c + Vector2(4, -14), 7, col)
				draw_line(c + Vector2(2, -5), c + Vector2(-6, 14), col, lw)
				draw_line(c + Vector2(-6, 14), c + Vector2(8, 22), col, lw)
				draw_line(c + Vector2(8, 22), c + Vector2(4, 36), col, lw)
				draw_line(c + Vector2(-6, 14), c + Vector2(-14, 36), col, lw)
				draw_line(c + Vector2(2, 0), c + Vector2(16, 4), col, lw - 1)
				draw_line(c + Vector2(8, 0), c + Vector2(28, -2), col, 3.0)
			_:
				draw_circle(c + Vector2(18, 24), 7, col)
				draw_line(c + Vector2(10, 28), c + Vector2(-16, 31), col, lw)
				draw_line(c + Vector2(-16, 31), c + Vector2(-34, 34), col, lw)
				draw_line(c + Vector2(14, 31), c + Vector2(34, 30), col, 3.0)

	## Body outline; zones tint from white to red with injury and flash when hit.
	func _draw_doll(c: Vector2) -> void:
		var tint := func(v: float) -> Color:
			return INK.lerp(DANGER, clampf(v, 0.0, 1.0))
		draw_circle(c + Vector2(0, -36), 6, tint.call(head_hit))
		draw_rect(Rect2(c + Vector2(-8, -28), Vector2(16, 28)), tint.call(maxf(torso_hit, 1.0 - health)))
		for s: float in [-1.0, 1.0]:
			draw_line(c + Vector2(s * 11, -26), c + Vector2(s * 15, 2), tint.call(arms), 5.0)
			draw_line(c + Vector2(s * 5, 2), c + Vector2(s * 7, 36), tint.call(legs), 6.0)


## Bottom-right: weapon name, rounds as ticks and a big count, magazines, fire mode.
class Ammo:
	extends Widget

	var weapon_name := ""
	var rounds := 0
	var capacity := 30
	var chambered := false
	var magazines := 0
	var mode := 0
	var modes: Array = []
	var reloading := 0.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(330, 112)
		size = custom_minimum_size

	func tick(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		_panel(Rect2(Vector2.ZERO, size))
		var f := _font()
		var low := capacity > 0 and rounds <= capacity / 4
		var count_col := DANGER if rounds == 0 else (WARN if low else INK)
		var count := "%d" % rounds + ("+1" if chambered and rounds < capacity else "")
		var cw := f.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
		draw_string(f, Vector2(size.x - 18 - cw, 70), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, count_col)
		draw_string(f, Vector2(18, 28), weapon_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		# Rounds: one tick per round, two rows when the magazine is large.
		var per_row := mini(capacity, 30)
		var rows := ceili(float(capacity) / per_row)
		var tick_w := 4.0
		var gap := 2.0
		for i in capacity:
			var row := i / per_row
			var col := i % per_row
			var r := Rect2(18 + col * (tick_w + gap), 42 + row * 16, tick_w, 12)
			draw_rect(r, INK if i < rounds else DIM)
		# Magazines in reserve.
		var y := 42.0 + rows * 16 + 8
		for i in mini(magazines, 8):
			var mr := Rect2(18 + i * 15, y, 10, 18)
			draw_rect(mr, INK)
			draw_rect(Rect2(mr.position + Vector2(2, -3), Vector2(6, 3)), INK)
		if magazines > 8:
			draw_string(f, Vector2(18 + 8 * 15, y + 16), "+%d" % (magazines - 8), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)
		if magazines == 0:
			draw_string(f, Vector2(18, y + 16), "SIN CARGADORES", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DANGER)
		# Fire mode: pips for semi / burst / auto, the active one lit.
		var px := size.x - 18 - 3 * 18
		for m in 3:
			var avail := modes.has(m)
			var on := m == mode
			var c := (ACCENT if on else INK) if avail else Color(0, 0, 0, 0)
			if not avail:
				continue
			var n: int = [1, 3, 5][m]
			for k in n:
				draw_rect(Rect2(px + m * 18 + (k % 3) * 4, 86 + (k / 3) * 7, 3, 5), c if on else Color(c, 0.35))
		if reloading > 0.0:
			draw_arc(Vector2(size.x - 40, 40), 16, -PI / 2, -PI / 2 + TAU * reloading, 32, ACCENT, 4.0)


## Centre: X that flashes on a confirmed hit (red when it killed).
class HitMarker:
	extends Widget

	var _a := 0.0
	var _lethal := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_hit(lethal: bool) -> void:
		_a = 1.0
		_lethal = lethal

	func tick(delta: float) -> void:
		if _a > 0.0:
			_a = move_toward(_a, 0.0, delta * 3.5)
			queue_redraw()

	func _draw() -> void:
		if _a <= 0.0:
			return
		var c := Color(0.95, 0.2, 0.15, _a) if _lethal else Color(1, 1, 1, _a)
		for s in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(s * 6.0, s * 14.0, Color(0, 0, 0, _a * 0.6), 4.0)
			draw_line(s * 6.0, s * 14.0, c, 2.0)


## Centre: red arcs pointing to where damage came from.
class DamageDirection:
	extends Widget

	var _marks: Array = []  # [world direction from player to source, alpha]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func add(from_dir: Vector3) -> void:
		_marks.append([from_dir, 1.0])
		if _marks.size() > 6:
			_marks.pop_front()

	func tick(delta: float, camera: Camera3D) -> void:
		for m in _marks:
			m[1] = move_toward(m[1], 0.0, delta * 0.7)
		_marks = _marks.filter(func(m: Array) -> bool: return m[1] > 0.0)
		if camera:
			set_meta("cam", camera.global_basis)
		queue_redraw()

	func _draw() -> void:
		if _marks.is_empty() or not has_meta("cam"):
			return
		var b: Basis = get_meta("cam")
		for m in _marks:
			var d: Vector3 = m[0]
			var fwd := Vector2(-b.z.x, -b.z.z).normalized()
			var right := Vector2(b.x.x, b.x.z).normalized()
			var flat := Vector2(d.x, d.z).normalized()
			var ang := atan2(flat.dot(right), flat.dot(fwd))  # 0 = ahead, +right
			var a := ang - PI / 2
			draw_arc(Vector2.ZERO, 150, a - 0.28, a + 0.28, 24, Color(0.85, 0.08, 0.05, 0.75 * m[1]), 10.0)
