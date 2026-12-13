extends Node3D
## Driving test area: a flat grid, the car, a camera and the telemetry overlay.
##
## The player drives by default. With the "--autotest" user argument
## (godot --headless --path game --fixed-fps 240 -- --autotest), a scripted
## driver takes over, runs its checks and quits. "--camera=cockpit" starts in the
## cockpit view.

@onready var _car: Car = $Car
@onready var _camera: CarCamera = $Camera
@onready var _telemetry: Telemetry = $Telemetry


func _ready() -> void:
	_camera.car = _car
	_telemetry.car = _car
	if "--camera=cockpit" in OS.get_cmdline_user_args():
		_camera.view = CarCamera.View.COCKPIT
	var driver: Node
	if "--autotest" in OS.get_cmdline_user_args():
		var autotest := AutotestDriver.new()
		autotest.car = _car
		driver = autotest
	else:
		var player := PlayerDriver.new()
		player.car = _car
		driver = player
	add_child(driver)
