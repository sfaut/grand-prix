class_name PlayerDriver
extends Node
## Drives a car from the keyboard or a gamepad.
##
## Keyboard: arrows or WASD, R to reset. Gamepad: right trigger throttle,
## left trigger brake, left stick steering, Start to reset. Keyboard steering
## is smoothed, and the steering range narrows with speed (a gamepad or a key
## can't dose small angles at high speed like a wheel can).


## The car to drive.
@export var car: Car
## Settings of the steering (settings/player_driver.tres).
@export var settings: PlayerDriverSettings = preload("res://settings/player_driver.tres")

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
	_read_gearbox(c)

	var pad := Input.get_joy_axis(0, JOY_AXIS_LEFT_X) if Input.get_connected_joypads().size() > 0 else 0.0
	var steer: float
	if absf(pad) > settings.pad_deadzone:
		steer = pad
		_key_steer = pad
	else:
		var target := Input.get_axis(&"steer_left", &"steer_right")
		var rate := settings.key_steer_rate if absf(target) > absf(_key_steer) else settings.key_return_rate
		_key_steer = move_toward(_key_steer, target, rate * delta)
		steer = _key_steer
	var range_factor := lerpf(1.0, settings.steer_range_min, clampf(absf(car.speed) / settings.steer_range_speed, 0.0, 1.0))
	c.steer = steer * range_factor


## Reads the gearbox actions: a shift while moving switches to manual; at a
## stop, the shifts select reverse or first in either mode.
func _read_gearbox(c: CarControls) -> void:
	if Input.is_action_just_pressed(&"toggle_gearbox"):
		c.automatic = not c.automatic
	var up := Input.is_action_just_pressed(&"shift_up")
	var down := Input.is_action_just_pressed(&"shift_down")
	if (up or down) and absf(car.speed) >= car.physics.stop_speed:
		c.automatic = false
	c.shift_up = c.shift_up or up
	c.shift_down = c.shift_down or down
