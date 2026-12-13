class_name CarCamera
extends Camera3D
## Follows a car: smoothed chase view or cockpit view, switched with the
## "switch_camera" action.

## Camera views, in switching order.
enum View { CHASE, COCKPIT }

## The car to follow.
@export var car: Car
## Settings of the views (settings/camera.tres).
@export var settings: CameraSettings = preload("res://settings/camera.tres")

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
			_heading = _heading.slerp(flat_forward, 1.0 - exp(-settings.chase_stiffness * delta)).normalized()
			var flat := Basis.looking_at(-_heading)
			global_position = xf.origin + flat * settings.chase_offset
			look_at(xf.origin + _heading * settings.chase_look_ahead + Vector3.UP * settings.chase_look_height)
		View.COCKPIT:
			var eye := settings.cockpit_offset
			if _driver:
				eye = car.to_local(_driver.global_position) + settings.eye_offset
			# The camera looks along -Z and the car's front is +Z: turn around, then tilt down.
			var look := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -deg_to_rad(settings.cockpit_tilt))
			global_transform = Transform3D(xf.basis * look, xf * eye)
	if _driver:
		_driver.visible = view != View.COCKPIT
	fov = settings.base_fov + settings.speed_fov * clampf(absf(car.speed) * 3.6 / settings.speed_fov_speed, 0.0, 1.0)
