class_name TrackDriver
extends Node
## Computer driver that laps a track: the starting point of the AI opponent.
##
## Steering: pure pursuit, aiming at a point of the centerline some way ahead
## (further at speed). Speed: the fastest one that the curvature ahead allows
## for a given lateral grip, accounting for the distance left to brake. It
## doses the pedals like a driver: eases off while the driven wheels spin or a
## wheel locks, presses again once they grip.

## Lateral acceleration the driver allows itself in corners, in m/s².
const CORNER_GRIP := 13.0
## Deceleration the driver counts on to slow down before a corner, in m/s².
const BRAKING := 18.0
## Speed the driver never exceeds, in m/s.
const MAX_SPEED := 85.0
## Look-ahead of the steering, in m at a standstill.
const AIM_BASE := 8.0
## Extra steering look-ahead, in s of travel at the current speed.
const AIM_TIME := 0.5
## Distance between curvature probes ahead, in m.
const PROBE_STEP := 10.0
## Slip ratio beyond which the driver eases off a pedal (spin or lock).
const TRACTION_SLIP := 0.12
## How fast the driver eases off a pedal, in full travel per second.
const PEDAL_RELEASE_RATE := 6.0
## How fast the driver presses a pedal again, in full travel per second.
const PEDAL_PRESS_RATE := 3.0

## The car to drive.
@export var car: Car
## The track to lap.
@export var track: FigureEightTrack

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

	var aim := car.to_local(track.point_at(_s + AIM_BASE + v * AIM_TIME))
	var c := car.controls
	c.steer = clampf(-atan2(aim.x, aim.z) / deg_to_rad(car.setup.max_steer_angle), -1.0, 1.0)

	var target := target_speed(v)
	var spinning := false
	var locking := false
	for w in car.wheels:
		spinning = spinning or (w.driven and w.slip_ratio > TRACTION_SLIP)
		locking = locking or w.slip_ratio < -TRACTION_SLIP
	if v < target:
		_throttle = _dose(_throttle, spinning, delta)
		_brake = 1.0
		c.throttle = _throttle
		c.brake = 0.0
	else:
		_brake = _dose(_brake, locking, delta)
		_throttle = 1.0
		c.throttle = 0.0
		c.brake = minf(_brake, clampf((v - target) * 0.4, 0.0, 1.0))


## Fastest speed allowed by the corners ahead, given the current speed [param v]
## (which sets how far ahead to look), in m/s.
func target_speed(v: float) -> float:
	var limit := MAX_SPEED
	var horizon := v * v / (2.0 * BRAKING) + 3.0 * PROBE_STEP
	var d := 0.0
	while d <= horizon:
		var corner := sqrt(CORNER_GRIP * _radius(_s + d))
		# Reachable now if the car can brake from it to the corner speed in d.
		limit = minf(limit, sqrt(corner * corner + 2.0 * BRAKING * d))
		d += PROBE_STEP
	return limit


## Radius of the centerline around distance [param s], in m, from the circle
## through three points 2 × PROBE_STEP apart (horizontal plane).
func _radius(s: float) -> float:
	var a := track.point_at(s)
	var b := track.point_at(s + 2.0 * PROBE_STEP)
	var c := track.point_at(s + 4.0 * PROBE_STEP)
	a.y = 0.0
	b.y = 0.0
	c.y = 0.0
	var area := (b - a).cross(c - a).length() * 0.5
	if area < 1e-3:
		return 1e6
	return a.distance_to(b) * b.distance_to(c) * c.distance_to(a) / (4.0 * area)


## Moves a dosed pedal: eases off while [param slipping], presses again
## otherwise. Returns the new position.
static func _dose(pedal: float, slipping: bool, delta: float) -> float:
	if slipping:
		return maxf(pedal - PEDAL_RELEASE_RATE * delta, 0.2)
	return minf(pedal + PEDAL_PRESS_RATE * delta, 1.0)
