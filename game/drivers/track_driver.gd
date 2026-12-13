class_name TrackDriver
extends Node
## Computer driver that laps a track: the starting point of the AI opponent.
##
## Steering: pure pursuit, aiming at a point of the centerline some way ahead
## (further at speed). Speed: the fastest one that the curvature ahead allows
## for a given lateral grip, accounting for the distance left to brake. It
## doses the pedals like a driver: eases off while the driven wheels spin or a
## wheel locks, presses again once they grip.


## The car to drive.
@export var car: Car
## The track to lap.
@export var track: FigureEightTrack
## Settings of the driver (settings/ai_driver.tres): a weaker driver is a file
## with less optimal values.
@export var settings: TrackDriverSettings = preload("res://settings/ai_driver.tres")

## Distance along the lap of the car, in m (negative before the first search).
var _s := -1.0
## Dosed throttle position (0 to 1).
var _throttle := 1.0
## Dosed brake position (0 to 1).
var _brake := 1.0


func _physics_process(delta: float) -> void:
	if car == null or track == null:
		return
	_s = track.nearest_s(car.global_position, _s)
	var v := car.linear_velocity.length()

	var aim := car.to_local(track.point_at(_s + settings.aim_base + v * settings.aim_time))
	var c := car.controls
	c.steer = clampf(-atan2(aim.x, aim.z) / deg_to_rad(car.setup.max_steer_angle), -1.0, 1.0)

	var target := target_speed(v)
	var spinning := false
	var locking := false
	for w in car.wheels:
		spinning = spinning or (w.driven and w.slip_ratio > settings.traction_slip)
		locking = locking or w.slip_ratio < -settings.traction_slip
	if v < target:
		_throttle = _dose(_throttle, spinning, delta)
		_brake = 1.0
		c.throttle = _throttle
		c.brake = 0.0
	else:
		_brake = _dose(_brake, locking, delta)
		_throttle = 1.0
		c.throttle = 0.0
		c.brake = minf(_brake, clampf((v - target) * settings.brake_gain, 0.0, 1.0))


## Fastest speed allowed by the corners ahead, given the current speed [param v]
## (which sets how far ahead to look), in m/s.
func target_speed(v: float) -> float:
	var limit := settings.max_speed
	var horizon := v * v / (2.0 * settings.braking) + settings.horizon_extra
	var d := 0.0
	while d <= horizon:
		var corner := sqrt(settings.corner_grip * _radius(_s + d))
		# Reachable now if the car can brake from it to the corner speed in d.
		limit = minf(limit, sqrt(corner * corner + 2.0 * settings.braking * d))
		d += settings.probe_step
	return limit


## Radius of the centerline around distance [param s], in m, from the circle
## through three points 2 × settings.probe_step apart (horizontal plane).
func _radius(s: float) -> float:
	var a := track.point_at(s)
	var b := track.point_at(s + 2.0 * settings.probe_step)
	var c := track.point_at(s + 4.0 * settings.probe_step)
	a.y = 0.0
	b.y = 0.0
	c.y = 0.0
	var area := (b - a).cross(c - a).length() * 0.5
	if area < 1e-3:
		return 1e6
	return a.distance_to(b) * b.distance_to(c) * c.distance_to(a) / (4.0 * area)


## Moves a dosed pedal: eases off while [param slipping], presses again
## otherwise. Returns the new position.
func _dose(pedal: float, slipping: bool, delta: float) -> float:
	if slipping:
		return maxf(pedal - settings.pedal_release_rate * delta, settings.pedal_min)
	return minf(pedal + settings.pedal_press_rate * delta, 1.0)
