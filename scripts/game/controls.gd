class_name Controls
extends RefCounted
## All keys and buttons in one place. Change them here.

const KEYS := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "slam": [KEY_CTRL, KEY_C, KEY_F], "dash": [KEY_SHIFT], "call": [KEY_E], "swap": [KEY_Q], "tool_seed": [KEY_1], "tool_bow": [KEY_2], "restart": [KEY_R],
	"pause": [KEY_ESCAPE, KEY_P], "mute": [KEY_M], "help": [KEY_TAB, KEY_F1], "accept": [KEY_ENTER, KEY_SPACE],
	"skip": [KEY_ENTER, KEY_KP_ENTER], "picture": [KEY_S],
}
## use and alt do something else for each tool: seed = throw / slam, bow = take me there / come here.
const MOUSE := {"use": MOUSE_BUTTON_LEFT, "alt": MOUSE_BUTTON_RIGHT}
## The mouse wheel also switches tools, see Avocado._unhandled_input().
const PAD := {"swap": JOY_BUTTON_LEFT_SHOULDER, "jump": JOY_BUTTON_A, "slam": JOY_BUTTON_B, "dash": JOY_BUTTON_X, "call": JOY_BUTTON_Y, "pause": JOY_BUTTON_START, "accept": JOY_BUTTON_A, "help": JOY_BUTTON_BACK, "skip": JOY_BUTTON_Y, "picture": JOY_BUTTON_X}
const STICK := {"forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0], "look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"use": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "alt": [JOY_AXIS_TRIGGER_LEFT, 1.0]}


static func setup() -> void:
	if InputMap.has_action("forward"):
		return
	for action: String in KEYS:
		_make(action)
		for key: Key in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
	for action: String in MOUSE:
		_make(action)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE[action]
		InputMap.action_add_event(action, e)
	for action: String in PAD:
		_make(action)
		var e := InputEventJoypadButton.new()
		e.button_index = PAD[action]
		InputMap.action_add_event(action, e)
	for action: String in STICK:
		_make(action)
		var e := InputEventJoypadMotion.new()
		e.axis = STICK[action][0]
		e.axis_value = STICK[action][1]
		InputMap.action_add_event(action, e)


static func _make(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
