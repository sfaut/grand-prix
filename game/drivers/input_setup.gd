class_name InputSetup
extends RefCounted
## Declares the game's input actions and their default bindings.
##
## Kept in code rather than in project.godot, where input events are
## serialized in a hard-to-read form.

## Each action with its keys, gamepad buttons and gamepad axes (axis, direction).
const BINDINGS := {
	&"accelerate": {"keys": [KEY_UP, KEY_W], "axes": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]]},
	&"brake": {"keys": [KEY_DOWN, KEY_S], "axes": [[JOY_AXIS_TRIGGER_LEFT, 1.0]]},
	&"steer_left": {"keys": [KEY_LEFT, KEY_A]},
	&"steer_right": {"keys": [KEY_RIGHT, KEY_D]},
	&"reset_car": {"keys": [KEY_R], "buttons": [JOY_BUTTON_START]},
	&"switch_camera": {"keys": [KEY_C], "buttons": [JOY_BUTTON_Y]},
	&"toggle_telemetry": {"keys": [KEY_F3, KEY_T], "buttons": [JOY_BUTTON_BACK]},
	&"toggle_minimap": {"keys": [KEY_M], "buttons": [JOY_BUTTON_DPAD_UP]},
}


## Adds the actions to the input map, once.
static func register() -> void:
	for action: StringName in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.1)
		var binding: Dictionary = BINDINGS[action]
		for key: Key in binding.get("keys", []):
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		for button: JoyButton in binding.get("buttons", []):
			var event := InputEventJoypadButton.new()
			event.button_index = button
			InputMap.action_add_event(action, event)
		for axis: Array in binding.get("axes", []):
			var event := InputEventJoypadMotion.new()
			event.axis = axis[0]
			event.axis_value = axis[1]
			InputMap.action_add_event(action, event)
