class_name PlayerDriver
extends Node
## Drives a car from the keyboard or a gamepad.
##
## Keyboard: arrows or WASD, R to reset. Gamepad: right trigger throttle,
## left trigger brake, left stick steering, Start to reset. Keyboard steering
## is smoothed, and the steering range narrows with speed (a gamepad or a key
## can't dose small angles at high speed like a wheel can).

## Steering speed towards the requested lock, keyboard only, in full locks per second.
const KEY_STEER_RATE := 3.0
## Steering speed back to center, keyboard only, in full locks per second.
const KEY_RETURN_RATE := 5.0
## Speed at which the steering range reaches its minimum, in m/s.
const STEER_RANGE_SPEED := 70.0
## Steering range kept at [constant STEER_RANGE_SPEED] (0 to 1).
const STEER_RANGE_MIN := 0.35

## The car to drive.
@export var car: Car

## Smoothed keyboard steering, -1 to 1.
var _key_steer := 0.0


func _ready() -> void:
	InputSetup.register()


func _physics_process(delta: float) -> void:
	if car == null:
		return
	var c := car.controls
	c.throttle = Input.get_action_strength(&"accelerate")
	c.brake = Input.get_action_strength(&"brake")
	if Input.is_action_just_pressed(&"reset_car"):
		c.reset = true

	var pad := Input.get_joy_axis(0, JOY_AXIS_LEFT_X) if Input.get_connected_joypads().size() > 0 else 0.0
	var steer: float
	if absf(pad) > 0.08:
		steer = pad
		_key_steer = pad
	else:
		var target := Input.get_axis(&"steer_left", &"steer_right")
		var rate := KEY_STEER_RATE if absf(target) > absf(_key_steer) else KEY_RETURN_RATE
		_key_steer = move_toward(_key_steer, target, rate * delta)
		steer = _key_steer
	var range_factor := lerpf(1.0, STEER_RANGE_MIN, clampf(absf(car.speed) / STEER_RANGE_SPEED, 0.0, 1.0))
	c.steer = steer * range_factor
