extends Node
## Registers the default input actions at startup.
##
## Bindings live in code (not only in project.godot) so they are reviewable in
## diffs, testable, and can later be rebound and persisted by a controls menu.
## Actions already defined in project.godot are left untouched.

const KEY := "key"
const MOUSE := "mouse"

## action name -> list of [type, code]
const DEFAULT_BINDINGS := {
	"move_forward": [[KEY, KEY_W]],
	"move_back": [[KEY, KEY_S]],
	"move_left": [[KEY, KEY_A]],
	"move_right": [[KEY, KEY_D]],
	"sprint": [[KEY, KEY_SHIFT]],
	"walk_toggle": [[KEY, KEY_X]],
	"jump": [[KEY, KEY_SPACE]],
	"crouch": [[KEY, KEY_C], [KEY, KEY_CTRL]],
	"prone": [[KEY, KEY_Z]],
	"lean_left": [[KEY, KEY_Q]],
	"lean_right": [[KEY, KEY_E]],
	"fire": [[MOUSE, MOUSE_BUTTON_LEFT]],
	"aim": [[MOUSE, MOUSE_BUTTON_RIGHT]],
	"interact": [[KEY, KEY_F]],
	"reload": [[KEY, KEY_R]],
	"fire_mode": [[KEY, KEY_B]],
	"check_mag": [[KEY, KEY_T]],
	"bandage": [[KEY, KEY_H]],
	"flashlight": [[KEY, KEY_L]],
	"pause": [[KEY, KEY_ESCAPE]],
	"toggle_debug": [[KEY, KEY_F3]],
	"toggle_ai_debug": [[KEY, KEY_F4]],
	"orders": [[KEY, KEY_V]],
	"toggle_fullscreen": [[KEY, KEY_F11]],
}


func _enter_tree() -> void:
	register_defaults()


static func register_defaults() -> void:
	for action: String in DEFAULT_BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for binding: Array in DEFAULT_BINDINGS[action]:
			InputMap.action_add_event(action, _make_event(binding[0], binding[1]))


static func _make_event(kind: String, code: int) -> InputEvent:
	if kind == MOUSE:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = code
		return mouse
	var key := InputEventKey.new()
	key.physical_keycode = code
	return key
