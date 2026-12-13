class_name ShowroomSettings
extends Resource
## Settings of the showroom camera.
##
## The values live in settings/showroom.tres; docs/implementation.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Orbit")
## Turning speed of the camera around the car, in rad/s.
@export var orbit_speed := 0.0
## Horizontal distance from the camera to the car, in m.
@export var orbit_distance := 0.0
## Height of the camera, in m.
@export var orbit_height := 0.0
## Angle of the camera at start, in rad.
@export var start_angle := 0.0
## Height of the point the camera looks at, in m.
@export var look_height := 0.0
