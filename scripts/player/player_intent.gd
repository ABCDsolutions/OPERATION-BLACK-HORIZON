class_name PlayerIntent
extends RefCounted
## What the player wants to do this physics frame. Filled from devices by
## [method read_from_input], or directly by tests/automation. One-shot
## triggers are cleared by the controller after each frame.

var move := Vector2.ZERO
var sprint := false
var lean := 0.0
# One-shot triggers
var jump := false
var crouch_toggle := false
var prone_toggle := false
var walk_toggle := false


func read_from_input() -> void:
	move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	sprint = Input.is_action_pressed("sprint")
	lean = Input.get_axis("lean_left", "lean_right")
	jump = jump or Input.is_action_just_pressed("jump")
	crouch_toggle = crouch_toggle or Input.is_action_just_pressed("crouch")
	prone_toggle = prone_toggle or Input.is_action_just_pressed("prone")
	walk_toggle = walk_toggle or Input.is_action_just_pressed("walk_toggle")


func clear_triggers() -> void:
	jump = false
	crouch_toggle = false
	prone_toggle = false
	walk_toggle = false


func reset() -> void:
	move = Vector2.ZERO
	sprint = false
	lean = 0.0
	clear_triggers()
