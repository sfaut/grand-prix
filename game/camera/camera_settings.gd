class_name CameraSettings
extends Resource
## Settings of the car camera: chase and cockpit views, field of view.
##
## The values live in settings/camera.tres; docs/implementation.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Chase")
## Position of the chase camera relative to the car, in its smoothed heading
## frame (front is +Z), in m.
@export var chase_offset := Vector3.ZERO
## How fast the chase camera swings behind the car when it turns (higher is
## stiffer), in 1/s.
@export var chase_stiffness := 0.0
## Distance ahead of the car that the chase camera looks at, in m.
@export var chase_look_ahead := 0.0
## Height above the car origin that the chase camera looks at, in m.
@export var chase_look_height := 0.0

@export_group("Cockpit")
## Eye position relative to the driver node of the car model (its origin sits at
## the base of the helmet), in the car's frame, in m.
@export var eye_offset := Vector3.ZERO
## Eye position used when the model has no driver node, in the car's frame, in
## m.
@export var cockpit_offset := Vector3.ZERO
## Downward tilt of the gaze in the cockpit view, in degrees.
@export var cockpit_tilt := 0.0

@export_group("Field of view")
## Field of view at rest, in degrees.
@export var base_fov := 0.0
## Extra field of view at speed_fov_speed, for the sense of speed, in degrees.
@export var speed_fov := 0.0
## Speed at which the extra field of view is reached, in km/h.
@export var speed_fov_speed := 0.0
