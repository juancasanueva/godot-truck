class_name Keys
extends RefCounted
## The controls, for keyboard and gamepad.

const KEYS := {
	"drive": [KEY_RIGHT, KEY_D], "brake": [KEY_LEFT, KEY_A], "lean_back": [KEY_UP, KEY_W], "lean_front": [KEY_DOWN, KEY_S],
	"camera": [KEY_C], "again": [KEY_R], "back": [KEY_ESCAPE, KEY_P], "ghost": [KEY_G], "horn": [KEY_H], "mute": [KEY_M], "full": [KEY_F11],
}
const BUTTONS := {"camera": JOY_BUTTON_Y, "again": JOY_BUTTON_X, "back": JOY_BUTTON_START, "ghost": JOY_BUTTON_LEFT_SHOULDER, "horn": JOY_BUTTON_B}
const AXES := {"drive": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "brake": [JOY_AXIS_TRIGGER_LEFT, 1.0], "lean_back": [JOY_AXIS_LEFT_Y, 1.0], "lean_front": [JOY_AXIS_LEFT_Y, -1.0]}


static func bind() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.18)
		for key: Key in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
		if BUTTONS.has(action):
			var b := InputEventJoypadButton.new()
			b.button_index = BUTTONS[action]
			InputMap.action_add_event(action, b)
		if AXES.has(action):
			var a := InputEventJoypadMotion.new()
			a.axis = AXES[action][0]
			a.axis_value = AXES[action][1]
			InputMap.action_add_event(action, a)
