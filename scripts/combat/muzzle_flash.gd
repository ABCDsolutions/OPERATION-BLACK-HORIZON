extends Sprite3D
## Short emissive pulse attached to the visible barrel tip.

const DURATION := 0.095
var _remaining := 0.0
var _light := OmniLight3D.new()


func _ready() -> void:
	texture = preload("res://assets/effects/muzzle_flash.svg")
	pixel_size = 0.0016
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.light_color = Color(1.0, 0.68, 0.3)
	_light.omni_range = 4.0
	add_child(_light)
	hide()
	set_process(false)


func pulse() -> void:
	_remaining = DURATION
	modulate.a = 1.0
	_light.light_energy = 4.0
	show()
	set_process(true)


func _process(delta: float) -> void:
	var strength := _remaining / DURATION
	modulate.a = sqrt(strength)
	_light.light_energy = 4.0 * strength
	if _remaining <= 0.0:
		hide()
		set_process(false)
	_remaining = maxf(0.0, _remaining - delta)
