class_name OrderWheel
extends Control
## Radial squad order menu. Hold the "orders" key, move the mouse towards an
## option and release to give it. The HUD feeds mouse motion while open.

const OPTIONS := ["Seguir", "Mantener posición", "Mover a (donde miras)", "Reagrupar",
	"Cambiar formación", "Reglas de enfrentamiento", "Sanitario: cúrame"]
const RADIUS := 150.0
const DEAD_ZONE := 30.0

var pointer := Vector2.ZERO
var selected := -1


## Option under a pointer offset from the centre (-1 inside the dead zone).
## Option 0 is straight up; the rest follow clockwise.
static func index_for(offset: Vector2, count: int) -> int:
	if offset.length() < DEAD_ZONE:
		return -1
	var ang := fposmod(atan2(offset.x, -offset.y), TAU)
	var step := TAU / count
	return int(fposmod(ang + step * 0.5, TAU) / step) % count


func open() -> void:
	pointer = Vector2.ZERO
	selected = -1
	visible = true
	queue_redraw()


func close() -> int:
	visible = false
	return selected


func move_pointer(rel: Vector2) -> void:
	pointer = (pointer + rel).limit_length(RADIUS)
	selected = index_for(pointer, OPTIONS.size())
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, RADIUS + 70.0, Color(0, 0, 0, 0.45))
	var font := get_theme_default_font()
	var step := TAU / OPTIONS.size()
	for i in OPTIONS.size():
		var ang := i * step
		var dir := Vector2(sin(ang), -cos(ang))
		var p := c + dir * RADIUS
		var col := Color(1, 0.85, 0.4) if i == selected else Color(0.9, 0.9, 0.85, 0.85)
		var text: String = OPTIONS[i]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(font, p - Vector2(w * 0.5, -6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col)
	draw_circle(c + pointer, 4.0, Color(1, 1, 1, 0.9))
