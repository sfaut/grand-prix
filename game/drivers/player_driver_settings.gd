class_name PlayerDriverSettings
extends Resource
## Settings of the player driver: keyboard throttle and steering, steering range.
##
## The values live in settings/player_driver.tres; settings/README.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Keyboard throttle")
## Speed of the keyboard throttle towards full, in full travel per second: a
## key is all or nothing, and a foot takes a moment to press the pedal down.
@export var key_throttle_rate := 0.0
## Speed of the keyboard throttle back to closed, in full travel per second.
@export var key_throttle_release_rate := 0.0

@export_group("Keyboard steering")
## Speed of the keyboard steering towards the key's lock, in full locks per
## second.
@export var key_steer_rate := 0.0
## Speed of the keyboard steering back to center, in full locks per second.
@export var key_return_rate := 0.0

@export_group("Gamepad")
## Stick or trigger travel below which the gamepad is ignored, and the keyboard
## used (0 to 1).
@export var pad_deadzone := 0.0

@export_group("Steering range")
## Speed at which the steering range reaches its minimum, in m/s.
@export var steer_range_speed := 0.0
## Share of the steering range kept at steer_range_speed: a key or a stick
## cannot dose small angles at speed like a wheel can.
@export var steer_range_min := 0.0
