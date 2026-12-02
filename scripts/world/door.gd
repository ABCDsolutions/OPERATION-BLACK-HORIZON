class_name Door
extends AnimatableBody3D
## Hinged door. The parent Node3D is the hinge; the door swings away from
## whoever opens it. Bullets pass through (wood).

const SFX := preload("res://assets/audio/sfx/door.wav")

@export var open_angle := 100.0
@export var swing_time := 0.7

var is_open := false
var _tween: Tween
var _audio: AudioStreamPlayer3D


func _ready() -> void:
	set_meta("material", "wood")
	_audio = AudioStreamPlayer3D.new()
	_audio.stream = SFX
	_audio.volume_db = -4.0
	add_child(_audio)
	_audio.tree_exiting.connect(_audio.stop)


func prompt(_user: Object) -> String:
	return "[F] " + ("Cerrar puerta" if is_open else "Abrir puerta")


func interact(user: Object) -> void:
	var hinge := get_parent() as Node3D
	var target := 0.0
	if not is_open:
		var side := 1.0
		if user is Node and (user as Node).get_parent() is Node3D:
			var who := ((user as Node).get_parent() as Node3D).global_position
			side = -signf(hinge.to_local(who).z) if absf(hinge.to_local(who).z) > 0.01 else 1.0
		target = open_angle * side
	is_open = not is_open
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(hinge, "rotation_degrees:y", target, swing_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_audio.pitch_scale = randf_range(0.9, 1.1)
	_audio.play()
