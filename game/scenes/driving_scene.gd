extends Node3D
## Driving scene: the car, a camera, the telemetry overlay and, when the scene
## has a child named "Track", the circuit the car starts on, with a lap timer
## and the race overlay (lap times, minimap).
##
## User arguments (after "--" on the Godot command line):
## - "--autotest": a scripted driver takes over, runs its checks and quits
##   (meant for the flat test ground);
## - "--camera=cockpit": starts in the cockpit view;
## - "--spawn=<m>": starts that many meters along the lap of the track;
## - "--driver=ai": the computer drives the car around the track.

## Settings of the session on the circuit (settings/race.tres).
@export var race: RaceSettings = preload("res://settings/race.tres")

@onready var _car: Car = $Car
@onready var _camera: CarCamera = $Camera
@onready var _telemetry: Telemetry = $Telemetry


func _ready() -> void:
	InputSetup.register()
	var args := OS.get_cmdline_user_args()
	_camera.car = _car
	_telemetry.car = _car
	if "--camera=cockpit" in args:
		_camera.view = CarCamera.View.COCKPIT
	var track := get_node_or_null(^"Track") as FigureEightTrack
	if track:
		var spawn := race.spawn_distance
		for arg in args:
			if arg.begins_with("--spawn="):
				spawn = arg.get_slice("=", 1).to_float()
		_car.place(track.spawn_transform(spawn))
		_car.reset_provider = track.spawn_near
		var timer := LapTimer.new()
		timer.car = _car
		timer.track = track
		timer.settings = race
		add_child(timer)
		var hud := Hud.new()
		hud.car = _car
		hud.track = track
		hud.lap_timer = timer
		add_child(hud)
	var driver: Node
	if track and "--driver=ai" in args:
		var ai := TrackDriver.new()
		ai.car = _car
		ai.track = track
		driver = ai
	elif "--autotest" in args:
		var autotest := AutotestDriver.new()
		autotest.car = _car
		driver = autotest
	else:
		var player := PlayerDriver.new()
		player.car = _car
		driver = player
	add_child(driver)
