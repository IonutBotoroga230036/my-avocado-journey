class_name Controls
extends RefCounted
## All keys and buttons in one place. The player can change the keys in the settings; whatever he
## never touched is as it is here. Keys are Godot key codes, mouse buttons are negative numbers.

const LEFT := -MOUSE_BUTTON_LEFT
const RIGHT := -MOUSE_BUTTON_RIGHT
const KEYS := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "dash": [KEY_SHIFT], "slam": [KEY_CTRL, KEY_C, KEY_F],
	"use": [LEFT], "alt": [RIGHT],  # these two do something else for each tool, see avocado.gd
	"call": [KEY_E], "swap": [KEY_Q], "view": [KEY_V], "tool_seed": [KEY_1], "tool_bow": [KEY_2],
	"look_up": [], "look_down": [], "look_left": [], "look_right": [],
	"skip": [KEY_ENTER, KEY_KP_ENTER], "restart": [KEY_R], "tips": [KEY_H], "help": [KEY_TAB, KEY_F1], "mute": [KEY_M],
	"pause": [KEY_ESCAPE, KEY_P], "accept": [KEY_ENTER, KEY_SPACE], "picture": [KEY_S],
}
## What he can change, and how it is called in the list.
const LIST := [
	["forward", "Walk forward"], ["back", "Walk back"], ["left", "Walk left"], ["right", "Walk right"], ["jump", "Jump"], ["dash", "Dash"], ["slam", "Slam, tiptoe"], ["call", "Call the seed"], ["swap", "Seed or bow"],
	["use", "Throw, fly there"], ["alt", "Slam, pull it here"], ["look_up", "Look up"], ["look_down", "Look down"], ["look_left", "Look left"], ["look_right", "Look right"], ["view", "Through his eyes"], ["skip", "Next line"], ["restart", "Start over"], ["tips", "Tips on or off"], ["mute", "Music on or off"]]
## Everything without a mouse: one hand walks, the other one looks around. Enter throws.
const ONE_KEYBOARD := {
	"forward": [KEY_UP], "back": [KEY_DOWN], "left": [KEY_LEFT], "right": [KEY_RIGHT],
	"look_up": [KEY_W], "look_down": [KEY_S], "look_left": [KEY_A], "look_right": [KEY_D],
	"use": [KEY_ENTER, LEFT], "alt": [KEY_BACKSPACE, RIGHT], "slam": [KEY_CTRL, KEY_C], "skip": [KEY_F, KEY_KP_ENTER]}
## These only count on one screen each, so they may share a key with something else.
const QUIET := ["accept", "picture"]
## The mouse wheel also switches tools, see Avocado._unhandled_input().
const PAD := {"swap": JOY_BUTTON_LEFT_SHOULDER, "jump": JOY_BUTTON_A, "slam": JOY_BUTTON_B, "dash": JOY_BUTTON_X, "call": JOY_BUTTON_Y, "pause": JOY_BUTTON_START, "accept": JOY_BUTTON_A, "help": JOY_BUTTON_BACK, "skip": JOY_BUTTON_Y, "picture": JOY_BUTTON_X, "view": JOY_BUTTON_RIGHT_STICK, "tips": JOY_BUTTON_DPAD_UP}
const STICK := {"forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0], "look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"use": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "alt": [JOY_AXIS_TRIGGER_LEFT, 1.0]}


static func setup() -> void:
	if InputMap.has_action("forward"):
		return
	for action: String in KEYS:
		InputMap.add_action(action, 0.25)
	for action: String in PAD:
		var e := InputEventJoypadButton.new()
		e.button_index = PAD[action]
		InputMap.action_add_event(action, e)
	for action: String in STICK:
		var e := InputEventJoypadMotion.new()
		e.axis = STICK[action][0]
		e.axis_value = STICK[action][1]
		InputMap.action_add_event(action, e)
	apply()


## Puts the keys he picked in place of the ones that were there. The controller stays as it is.
static func apply() -> void:
	if not InputMap.has_action("forward"):
		return
	for action: String in KEYS:
		for old in InputMap.action_get_events(action):
			if old is InputEventKey or old is InputEventMouseButton:
				InputMap.action_erase_event(action, old)
		for code: int in keys_of(action):
			if code < 0:
				var m := InputEventMouseButton.new()
				m.button_index = -code as MouseButton
				InputMap.action_add_event(action, m)
			else:
				var k := InputEventKey.new()
				k.physical_keycode = code as Key
				InputMap.action_add_event(action, k)


## Which keys do this right now. The first one is the one that is shown.
static func keys_of(action: String) -> Array:
	return (Save.read("controls", "keys") as Dictionary).get(action, KEYS.get(action, []))


## This key does that from now on. If it did something else before, the two swap places, so
## nothing is ever left without a key.
static func change(action: String, code: int) -> void:
	var all: Dictionary = (Save.read("controls", "keys") as Dictionary).duplicate(true)
	var before := keys_of(action)
	for other: String in KEYS:
		if other == action or other in QUIET or not keys_of(other).has(code):
			continue
		var list := keys_of(other).duplicate()
		list.erase(code)
		if list.is_empty() and not before.is_empty():
			list.append(before[0])
		all[other] = list
	var now := before.slice(1)
	now.erase(code)
	now.push_front(code)
	all[action] = now
	Save.write("controls", "keys", all)
	apply()


## A whole set at once: {} is mouse and keyboard, the way the game comes.
static func use_set(keys: Dictionary) -> void:
	Save.write("controls", "keys", keys.duplicate(true))
	Save.write("controls", "follow", not keys.is_empty())
	apply()


static func is_set(keys: Dictionary) -> bool:
	return (Save.read("controls", "keys") as Dictionary) == keys


## How the first key of an action is drawn, see prompt.gd: "key:Shift", "mouse:L" or "".
static func look_of(action: String) -> String:
	var keys := keys_of(action)
	if keys.is_empty():
		return ""
	var code: int = keys[0]
	if code < 0:
		return "mouse:" + str({1: "L", 2: "R", 3: "M"}.get(-code, str(-code)))
	return "key:" + label(code)


static func label(code: int) -> String:
	match code:
		KEY_ESCAPE: return "Esc"
		KEY_ENTER, KEY_KP_ENTER: return "Enter"
		KEY_BACKSPACE: return "Bksp"
		KEY_PAGEUP: return "PgUp"
		KEY_PAGEDOWN: return "PgDn"
		KEY_CAPSLOCK: return "Caps"
		KEY_INSERT: return "Ins"
		KEY_DELETE: return "Del"
	return OS.get_keycode_string(code as Key).replace("Kp ", "Num ")
