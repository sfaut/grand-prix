class_name ControlsSettings
extends Resource
## Bindings of the game's input actions: keys, gamepad buttons and gamepad axes.
##
## The values live in settings/controls.tres; settings/README.md documents
## each one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.
##
## Each binding is a string "<kind>:<name>":
## - "key:<name>": a keyboard key by its position, named after the QWERTY key
##   at that position as Godot names keys ("W", "Up", "F3", "Space"): "key:W"
##   is the key under 2 whatever the layout, Z on an AZERTY keyboard. Suited
##   to the driving keys, whose layout matters;
## - "label:<name>": a keyboard key by the letter printed on it, wherever the
##   layout puts it: "label:M" is the M key on QWERTY and AZERTY alike. Suited
##   to keys chosen for their initial;
## - "button:<name>": a gamepad button, see InputSetup.BUTTONS;
## - "axis:<name>": a gamepad axis pushed one way, see InputSetup.AXES.

@export_group("Driving")
## Throttle.
@export var accelerate := PackedStringArray()
## Brake, and reverse when held at a stop.
@export var brake := PackedStringArray()
## Steer left.
@export var steer_left := PackedStringArray()
## Steer right.
@export var steer_right := PackedStringArray()
## Put the car back on the road.
@export var reset_car := PackedStringArray()

@export_group("Gearbox")
## Shift up; from reverse at a stop, engage first.
@export var shift_up := PackedStringArray()
## Shift down; from first at a stop, engage reverse.
@export var shift_down := PackedStringArray()
## Switch the gearbox between automatic and manual.
@export var toggle_gearbox := PackedStringArray()

@export_group("Views")
## Switch between the chase and cockpit views.
@export var switch_camera := PackedStringArray()
## Show or hide the telemetry.
@export var toggle_telemetry := PackedStringArray()
## Switch the minimap between rotating and fixed.
@export var toggle_minimap := PackedStringArray()

@export_group("Response")
## Share of a trigger or stick travel below which an action is not pressed
## (0 to 1).
@export var deadzone := 0.0
