extends Node3D
## Showroom: displays the imported car under a slowly orbiting camera.
##
## Used to check a car exported by the configurator: scale (meters),
## orientation (front towards +Z) and part hierarchy, printed at startup.

## Orbit of the camera (settings/showroom.tres).
@export var settings: ShowroomSettings = preload("res://settings/showroom.tres")

## Current camera angle around the car, in radians.
var _angle := 0.0
## Orbit speed of the camera, in rad/s (0 for a fixed view).
var _orbit_speed := 0.0

@onready var _camera: Camera3D = $Camera
@onready var _car: Node3D = $Car


func _ready() -> void:
	_angle = settings.start_angle
	_orbit_speed = settings.orbit_speed
	# A fixed view can be asked from the command line: godot --path game -- --angle=90
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--angle="):
			_angle = deg_to_rad(arg.trim_prefix("--angle=").to_float())
			_orbit_speed = 0.0
	_print_hierarchy(_car, 0)


func _process(delta: float) -> void:
	_angle += _orbit_speed * delta
	var s := settings
	_camera.position = Vector3(sin(_angle), 0.0, cos(_angle)) * s.orbit_distance + Vector3.UP * s.orbit_height
	_camera.look_at(Vector3.UP * s.look_height)


## Prints the node tree under [param node], with each part's type from its glTF extras.
func _print_hierarchy(node: Node, depth: int) -> void:
	var extras: Dictionary = node.get_meta(&"extras", {})
	var part: String = extras.get("part", "")
	print("%s%s%s" % ["  ".repeat(depth), node.name, " (%s)" % part if part else ""])
	for child in node.get_children():
		_print_hierarchy(child, depth + 1)
