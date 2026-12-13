extends Node3D
## Showroom: displays the imported car under a slowly orbiting camera.
##
## Used to check a car exported by the configurator: scale (meters),
## orientation (front towards +Z) and part hierarchy, printed at startup.

## Orbit speed of the camera, in radians per second.
@export var orbit_speed := 0.25

## Distance from the camera to the car's center, in meters.
@export var orbit_distance := 8.0

## Height of the camera above the ground, in meters.
@export var orbit_height := 2.6

## Current camera angle around the car, in radians.
var _angle := 0.8

@onready var _camera: Camera3D = $Camera
@onready var _car: Node3D = $Car


func _ready() -> void:
	# A fixed view can be asked from the command line: godot --path game -- --angle=90
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--angle="):
			_angle = deg_to_rad(arg.trim_prefix("--angle=").to_float())
			orbit_speed = 0.0
	_print_hierarchy(_car, 0)


func _process(delta: float) -> void:
	_angle += orbit_speed * delta
	_camera.position = Vector3(sin(_angle), 0.0, cos(_angle)) * orbit_distance + Vector3.UP * orbit_height
	_camera.look_at(Vector3(0.0, 0.35, 0.0))


## Prints the node tree under [param node], with each part's type from its glTF extras.
func _print_hierarchy(node: Node, depth: int) -> void:
	var extras: Dictionary = node.get_meta(&"extras", {})
	var part: String = extras.get("part", "")
	print("%s%s%s" % ["  ".repeat(depth), node.name, " (%s)" % part if part else ""])
	for child in node.get_children():
		_print_hierarchy(child, depth + 1)
