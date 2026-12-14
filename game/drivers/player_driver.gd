class_name PlayerDriver
extends Node
## Drives a car from the keyboard or a gamepad.
##
## Bindings in settings/controls.tres. The keyboard throttle and steering are
## smoothed (a key is all or nothing). A steering key held down turns the
## front wheels as far as the tyres grip at the current speed, no further; the
## stick's range narrows with speed (it can't dose small angles at high speed
## like a wheel can). The gearbox starts automatic; a shift up or down while moving
## makes it manual, and the gearbox toggle switches between the two.


## The car to drive.
@export var car: Car
## Settings of the steering (settings/player_driver.tres).
@export var settings: PlayerDriverSettings = preload("res://settings/player_driver.tres")

## Smoothed keyboard steering, -1 to 1.
var _key_steer := 0.0
## Smoothed keyboard throttle, 0 to 1.
var _key_throttle := 0.0


func _ready() -> void:
	InputSetup.register()


func _physics_process(delta: float) -> void:
	if car == null:
		return
	var c := car.controls
	var has_pad := Input.get_connected_joypads().size() > 0
	var trigger := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) if has_pad else 0.0
	var pedal := Input.get_action_strength(&"accelerate")
	if trigger > settings.pad_deadzone:
		c.throttle = pedal
		_key_throttle = pedal
	else:
		var rate := settings.key_throttle_rate if pedal > _key_throttle else settings.key_throttle_release_rate
		_key_throttle = move_toward(_key_throttle, pedal, rate * delta)
		c.throttle = _key_throttle
	c.brake = Input.get_action_strength(&"brake")
	if Input.is_action_just_pressed(&"reset_car"):
		c.reset = true
	_read_gearbox(c)

	var pad := Input.get_joy_axis(0, JOY_AXIS_LEFT_X) if has_pad else 0.0
	if absf(pad) > settings.pad_deadzone:
		_key_steer = pad
		var range_factor := lerpf(1.0, settings.steer_range_min, clampf(absf(car.speed) / settings.steer_range_speed, 0.0, 1.0))
		c.steer = pad * range_factor
	else:
		var target := Input.get_axis(&"steer_left", &"steer_right")
		var rate := settings.key_steer_rate if absf(target) > absf(_key_steer) else settings.key_return_rate
		_key_steer = move_toward(_key_steer, target, rate * delta)
		c.steer = _key_steer * _key_steer_range()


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


## Share of the steering lock a held steering key gives at the car's speed:
## the road-wheel angle of a turn taken at key_grip, atan(wheelbase / R) with
## R = v² / (key_grip·g), plus key_slip_share of the tyre's peak slip angle,
## within the full lock. A key is all or nothing; beyond this angle the front
## tyres would only slide further past their grip.
func _key_steer_range() -> float:
	var lock := deg_to_rad(car.setup.max_steer_angle)
	var v := absf(car.speed)
	if v < 0.1 or lock <= 0.0:
		return 1.0
	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	var radius := v * v / (settings.key_grip * gravity)
	var angle := atan(car.wheelbase() / radius) + settings.key_slip_share * atan(car.setup.peak_slip_angle)
	return clampf(angle / lock, 0.0, 1.0)
