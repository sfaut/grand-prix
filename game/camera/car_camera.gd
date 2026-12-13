class_name CarCamera
extends Camera3D
## Follows a car: smoothed chase view or cockpit view, switched with the
## "switch_camera" action.

## Camera views, in switching order.
enum View { CHASE, COCKPIT }

## The car to follow.
@export var car: Car
## Chase view: offset behind and above the car, in the car's local space (front is +Z).
@export var chase_offset := Vector3(0.0, 1.5, -6.0)
## Chase view: how fast the camera swings behind the car when it turns (higher is stiffer).
@export var chase_stiffness := 4.0
## Cockpit view: eye position relative to the driver node of the car model
## (its origin sits at the base of the helmet), in the car's local space.
@export var eye_offset := Vector3(0.0, 0.125, 0.06)
## Cockpit view: eye position used when the model has no driver, in the car's local space.
@export var cockpit_offset := Vector3(0.0, 0.68, 0.1)
## Cockpit view: downward tilt of the gaze, in degrees.
@export var cockpit_tilt := 3.0
## Field of view at rest, in degrees.
@export var base_fov := 60.0
## Extra field of view at 300 km/h, in degrees: widens with speed for the feel.
@export var speed_fov := 12.0

## Current view.
var view := View.CHASE
## Smoothed horizontal heading followed by the chase view.
var _heading := Vector3.ZERO
## Driver node of the car model, hidden in the cockpit view (the eye is inside the helmet).
var _driver: Node3D


func _physics_process(delta: float) -> void:
	if car == null:
		return
	if InputMap.has_action(&"switch_camera") and Input.is_action_just_pressed(&"switch_camera"):
		view = (view + 1) % View.size() as View
	if _driver == null:
		_driver = car.find_child("Driver", true, false) as Node3D
	var xf := car.global_transform
	var forward := xf.basis.z
	match view:
		View.CHASE:
			# Only the heading is smoothed, so the camera keeps its distance at any
			# speed; it ignores roll and pitch so the horizon stays level.
			var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
			if _heading == Vector3.ZERO:
				_heading = flat_forward
			_heading = _heading.slerp(flat_forward, 1.0 - exp(-chase_stiffness * delta)).normalized()
			var flat := Basis.looking_at(-_heading)
			global_position = xf.origin + flat * chase_offset
			look_at(xf.origin + _heading * 3.0 + Vector3.UP * 0.6)
		View.COCKPIT:
			var eye := cockpit_offset
			if _driver:
				eye = car.to_local(_driver.global_position) + eye_offset
			# The camera looks along -Z and the car's front is +Z: turn around, then tilt down.
			var look := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -deg_to_rad(cockpit_tilt))
			global_transform = Transform3D(xf.basis * look, xf * eye)
	if _driver:
		_driver.visible = view != View.COCKPIT
	fov = base_fov + speed_fov * clampf(absf(car.speed) / (300.0 / 3.6), 0.0, 1.0)
