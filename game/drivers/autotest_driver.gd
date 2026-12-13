class_name AutotestDriver
extends Node
## Scripted driver that checks the car's behavior and prints a report.
##
## Run headless on the flat test ground with:
## godot --headless --path game --fixed-fps 240 res://scenes/test_ground.tscn -- --autotest
## Add "--trace" to print the telemetry every second.
## Phases: settle at rest, full throttle in a straight line, full braking,
## rest, then a steady circle at 90 km/h. Like a driver, it doses the pedals:
## it eases off when the driven wheels spin or a wheel locks, and presses
## again once they grip. The report gives acceleration times, top speed, braking
## distance, lateral grip and whether the car stays still at rest; the
## process exits with code 1 when a check fails.

## Slip ratio beyond which the driver eases off a pedal (spin or lock).
const TRACTION_SLIP := 0.12
## How fast the driver eases off a pedal, in full travel per second.
const PEDAL_RELEASE_RATE := 6.0
## How fast the driver presses a pedal again, in full travel per second.
const PEDAL_PRESS_RATE := 3.0
## Lowest pedal position the driver eases off to.
const PEDAL_MIN := 0.2
## Target speed of the circle phase, in km/h.
const CIRCLE_SPEED := 90.0
## Steering held during the circle phase (-1 to 1).
const CIRCLE_STEER := 0.25

## The car under test.
@export var car: Car

## Elapsed test time, in s.
var _time := 0.0
## Current phase name.
var _phase := "settle"
## Time at which the current phase started, in s.
var _phase_start := 0.0
## Measurements gathered during the run.
var _results := {}
## Position when braking started.
var _brake_start := Vector3.ZERO
## Speed when braking started, in km/h.
var _brake_speed := 0.0
## Lateral acceleration samples of the circle phase, in g.
var _lateral := PackedFloat32Array()
## Largest body sideslip angle seen in the circle phase, in degrees.
var _max_sideslip := 0.0
## Largest speed seen during the rest phase, in m/s.
var _rest_drift := 0.0
## Current pedal position, dosed against wheelspin or lock (0 to 1).
var _pedal := 1.0
## A NaN or an infinite value appeared.
var _broken := false
## Print the telemetry every second ("--trace" user argument).
var _trace := "--trace" in OS.get_cmdline_user_args()
## Time of the last trace, in s.
var _last_trace := -1.0


func _physics_process(delta: float) -> void:
	if car == null:
		return
	_time += delta
	var c := car.controls
	var t := _time - _phase_start
	var kmh := car.speed * 3.6
	if not is_finite(car.linear_velocity.length()) or not is_finite(car.rpm):
		_broken = true
		_finish()
		return
	if _trace and _time - _last_trace >= 1.0:
		_last_trace = _time
		print("[%.0f s, %s]\n%s" % [_time, _phase, Telemetry.describe(car)])

	match _phase:
		"settle":
			c.throttle = 0.0
			c.brake = 0.0
			c.steer = 0.0
			if t > 1.5:
				_results["rest_height_m"] = car.global_position.y
				_next("accelerate")
		"accelerate":
			c.throttle = _dose(_driven_slip() > TRACTION_SLIP, delta)
			if kmh >= 100.0 and not _results.has("0_100_s"):
				_results["0_100_s"] = t
			if kmh >= 200.0 and not _results.has("0_200_s"):
				_results["0_200_s"] = t
			if t > 30.0:
				_results["speed_after_30s_kmh"] = kmh
				_results["gear_after_30s"] = car.gear
				_brake_start = car.global_position
				_brake_speed = kmh
				_next("brake")
		"brake":
			c.throttle = 0.0
			c.brake = _dose(_locked_slip() < -TRACTION_SLIP, delta)
			if car.speed < 0.05:
				_results["braking_from_kmh"] = _brake_speed
				_results["braking_distance_m"] = car.global_position.distance_to(_brake_start)
				_results["braking_time_s"] = t
				_next("rest")
		"rest":
			c.brake = 0.0
			if t > 0.5:
				_rest_drift = maxf(_rest_drift, car.linear_velocity.length())
			if t > 3.0:
				_results["rest_drift_ms"] = _rest_drift
				_results["gear_at_rest"] = car.gear
				_next("circle")
		"circle":
			var error := CIRCLE_SPEED - kmh
			c.throttle = clampf(error * 0.15, 0.0, 1.0)
			if _driven_slip() > TRACTION_SLIP:
				c.throttle *= 0.5
			c.brake = clampf(-error * 0.05, 0.0, 1.0)
			c.steer = CIRCLE_STEER
			if t > 12.0:
				_lateral.append(car.linear_velocity.cross(car.angular_velocity).length() / 9.8)
				var local := car.global_transform.basis.inverse() * car.linear_velocity
				_max_sideslip = maxf(_max_sideslip, absf(rad_to_deg(atan2(local.x, local.z))))
			if t > 20.0:
				var total := 0.0
				for g in _lateral:
					total += g
				_results["circle_speed_kmh"] = kmh
				_results["circle_lateral_g"] = total / maxi(_lateral.size(), 1)
				_results["circle_max_sideslip_deg"] = _max_sideslip
				_finish()


## Largest slip ratio among the driven wheels.
func _driven_slip() -> float:
	var slip := 0.0
	for w in car.wheels:
		if w.driven:
			slip = maxf(slip, w.slip_ratio)
	return slip


## Lowest slip ratio among all wheels (most negative: the wheel nearest to lock).
func _locked_slip() -> float:
	var slip := 0.0
	for w in car.wheels:
		slip = minf(slip, w.slip_ratio)
	return slip


## Moves the dosed pedal: eases off while [param slipping], presses again
## otherwise. Returns the new position.
func _dose(slipping: bool, delta: float) -> float:
	if slipping:
		_pedal = maxf(_pedal - PEDAL_RELEASE_RATE * delta, PEDAL_MIN)
	else:
		_pedal = minf(_pedal + PEDAL_PRESS_RATE * delta, 1.0)
	return _pedal


## Starts phase [param name].
func _next(name: String) -> void:
	_phase = name
	_pedal = 1.0
	_phase_start = _time


## Prints the report and quits with code 0 when every check passes, 1 otherwise.
func _finish() -> void:
	var top: float = _results.get("speed_after_30s_kmh", 0.0)
	var checks := {
		"no NaN or infinite value": not _broken,
		"0-100 km/h under 3.5 s": _results.get("0_100_s", 99.0) < 3.5,
		"top speed 290-350 km/h": top > 290.0 and top < 350.0,
		"stops from top speed within 150 m": _results.get("braking_distance_m", 999.0) < 150.0,
		"still at rest (below 0.02 m/s)": _results.get("rest_drift_ms", 1.0) < 0.02,
		"circle at 90 km/h above 1.2 g": _results.get("circle_lateral_g", 0.0) > 1.2,
		"no spin in the circle (sideslip below 10°)": _results.get("circle_max_sideslip_deg", 99.0) < 10.0,
	}
	print("--- Autotest results ---")
	for key: String in _results:
		print("%s: %s" % [key, _results[key]])
	var failed := 0
	for check: String in checks:
		print("[%s] %s" % ["ok" if checks[check] else "FAIL", check])
		if not checks[check]:
			failed += 1
	get_tree().quit(1 if failed else 0)
