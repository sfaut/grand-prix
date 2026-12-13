class_name PlayerDriverSettings
extends Resource
## Settings of the player driver: keyboard steering and steering range.
##
## The values live in settings/player_driver.tres; docs/implementation.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Keyboard steering")
## Speed of the keyboard steering towards the key's lock, in full locks per
## second.
@export var key_steer_rate := 0.0
## Speed of the keyboard steering back to center, in full locks per second.
@export var key_return_rate := 0.0

@export_group("Gamepad")
## Stick deflection below which the gamepad steering is ignored (0 to 1).
@export var pad_deadzone := 0.0

@export_group("Steering range")
## Speed at which the steering range reaches its minimum, in m/s.
@export var steer_range_speed := 0.0
## Share of the steering range kept at steer_range_speed: a key or a stick
## cannot dose small angles at speed like a wheel can.
@export var steer_range_min := 0.0
