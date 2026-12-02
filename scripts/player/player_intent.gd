class_name PlayerIntent
extends RefCounted
## What the player wants to do this physics frame. Filled from devices by
## [method read_from_input], or directly by tests/automation. One-shot
## triggers are cleared by the controller after each frame.

var move := Vector2.ZERO
var sprint := false
var lean := 0.0
var fire := false
var aim := false
# One-shot triggers
var jump := false
var crouch_toggle := false
var prone_toggle := false
var walk_toggle := false
var reload := false
var fire_mode := false
var check_mag := false
var bandage := false
var interact := false
var flashlight := false


func read_from_input() -> void:
	move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	sprint = Input.is_action_pressed("sprint")
	lean = Input.get_axis("lean_left", "lean_right")
	jump = jump or Input.is_action_just_pressed("jump")
	crouch_toggle = crouch_toggle or Input.is_action_just_pressed("crouch")
	prone_toggle = prone_toggle or Input.is_action_just_pressed("prone")
	walk_toggle = walk_toggle or Input.is_action_just_pressed("walk_toggle")
	fire = Input.is_action_pressed("fire")
	aim = Input.is_action_pressed("aim")
	reload = reload or Input.is_action_just_pressed("reload")
	fire_mode = fire_mode or Input.is_action_just_pressed("fire_mode")
	check_mag = check_mag or Input.is_action_just_pressed("check_mag")
	bandage = bandage or Input.is_action_just_pressed("bandage")
	interact = interact or Input.is_action_just_pressed("interact")
	flashlight = flashlight or Input.is_action_just_pressed("flashlight")


func clear_triggers() -> void:
	jump = false
	crouch_toggle = false
	prone_toggle = false
	walk_toggle = false
	reload = false
	fire_mode = false
	check_mag = false
	bandage = false
	interact = false
	flashlight = false


func reset() -> void:
	move = Vector2.ZERO
	sprint = false
	lean = 0.0
	fire = false
	aim = false
	clear_triggers()
