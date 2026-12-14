class_name InputSetup
extends RefCounted
## Declares the game's input actions with the bindings of settings/controls.tres.
##
## The bindings live in a data file rather than in project.godot, where input
## events are serialized in a hard-to-read form.

## Actions declared, each read from the property of the same name of the
## controls settings.
const ACTIONS: Array[StringName] = [
	&"accelerate", &"brake", &"steer_left", &"steer_right", &"reset_car",
	&"shift_up", &"shift_down", &"toggle_gearbox", &"switch_camera", &"toggle_telemetry", &"toggle_minimap",
]

## Gamepad button names usable in a binding ("button:<name>"), SDL layout:
## a, b, x, y are the bottom, right, left and top face buttons.
const BUTTONS := {
	"a": JOY_BUTTON_A, "b": JOY_BUTTON_B, "x": JOY_BUTTON_X, "y": JOY_BUTTON_Y,
	"back": JOY_BUTTON_BACK, "guide": JOY_BUTTON_GUIDE, "start": JOY_BUTTON_START,
	"left_stick": JOY_BUTTON_LEFT_STICK, "right_stick": JOY_BUTTON_RIGHT_STICK,
	"left_shoulder": JOY_BUTTON_LEFT_SHOULDER, "right_shoulder": JOY_BUTTON_RIGHT_SHOULDER,
	"dpad_up": JOY_BUTTON_DPAD_UP, "dpad_down": JOY_BUTTON_DPAD_DOWN,
	"dpad_left": JOY_BUTTON_DPAD_LEFT, "dpad_right": JOY_BUTTON_DPAD_RIGHT,
}

## Gamepad axis names usable in a binding ("axis:<name>"): an axis and the
## direction it is pushed (stick up is negative y).
const AXES := {
	"left_left": [JOY_AXIS_LEFT_X, -1.0], "left_right": [JOY_AXIS_LEFT_X, 1.0],
	"left_up": [JOY_AXIS_LEFT_Y, -1.0], "left_down": [JOY_AXIS_LEFT_Y, 1.0],
	"right_left": [JOY_AXIS_RIGHT_X, -1.0], "right_right": [JOY_AXIS_RIGHT_X, 1.0],
	"right_up": [JOY_AXIS_RIGHT_Y, -1.0], "right_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"trigger_left": [JOY_AXIS_TRIGGER_LEFT, 1.0], "trigger_right": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
}

## Default bindings.
const DEFAULT_CONTROLS := preload("res://settings/controls.tres")


## Adds the actions to the input map, once, with the bindings of
## [param controls] (settings/controls.tres by default).
static func register(controls: ControlsSettings = null) -> void:
	if controls == null:
		controls = DEFAULT_CONTROLS
	for action in ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, controls.deadzone)
		for binding: String in controls.get(action):
			var event := _event(binding)
			if event:
				InputMap.action_add_event(action, event)
			else:
				push_error("Controls: unknown binding \"%s\" for %s" % [binding, action])


## Builds the input event of a binding ("key:W", "label:M", "button:start",
## "axis:trigger_right"), or null if it names nothing known.
static func _event(binding: String) -> InputEvent:
	var kind := binding.get_slice(":", 0)
	var name := binding.get_slice(":", 1)
	match kind:
		"key", "label":
			var keycode := OS.find_keycode_from_string(name)
			if keycode == KEY_NONE:
				return null
			var key := InputEventKey.new()
			# "key" is a position on the keyboard, "label" the letter printed
			# on the key, whatever its position in the layout.
			if kind == "key":
				key.physical_keycode = keycode
			else:
				key.keycode = keycode
			return key
		"button":
			if not BUTTONS.has(name):
				return null
			var button := InputEventJoypadButton.new()
			button.button_index = BUTTONS[name]
			return button
		"axis":
			if not AXES.has(name):
				return null
			var motion := InputEventJoypadMotion.new()
			motion.axis = AXES[name][0]
			motion.axis_value = AXES[name][1]
			return motion
	return null
