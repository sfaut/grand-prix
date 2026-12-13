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


## The car under test.
@export var car: Car
## Settings of the phases and checks (settings/autotest.tres).
@export var settings: AutotestSettings = preload("res://settings/autotest.tres")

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
			if t > settings.settle_time:
				_results["rest_height_m"] = car.global_position.y
				_next("accelerate")
		"accelerate":
			c.throttle = _dose(_driven_slip() > settings.traction_slip, delta)
			if kmh >= 100.0 and not _results.has("0_100_s"):
				_results["0_100_s"] = t
			if kmh >= 200.0 and not _results.has("0_200_s"):
				_results["0_200_s"] = t
			if t > settings.accelerate_time:
				_results["speed_after_30s_kmh"] = kmh
				_results["gear_after_30s"] = car.gear
				_brake_start = car.global_position
				_brake_speed = kmh
				_next("brake")
		"brake":
			c.throttle = 0.0
			c.brake = _dose(_locked_slip() < -settings.traction_slip, delta)
			if car.speed < settings.stop_speed:
				_results["braking_from_kmh"] = _brake_speed
				_results["braking_distance_m"] = car.global_position.distance_to(_brake_start)
				_results["braking_time_s"] = t
				_next("rest")
		"rest":
			c.brake = 0.0
			if t > settings.rest_settle:
				_rest_drift = maxf(_rest_drift, car.linear_velocity.length())
			if t > settings.rest_time:
				_results["rest_drift_ms"] = _rest_drift
				_results["gear_at_rest"] = car.gear
				_next("circle")
		"circle":
			var error := settings.circle_speed - kmh
			c.throttle = clampf(error * settings.circle_throttle_gain, 0.0, 1.0)
			if _driven_slip() > settings.traction_slip:
				c.throttle *= settings.circle_spin_throttle
			c.brake = clampf(-error * settings.circle_brake_gain, 0.0, 1.0)
			c.steer = settings.circle_steer
			if t > settings.circle_measure_start:
				_lateral.append(car.linear_velocity.cross(car.angular_velocity).length() / 9.8)
				var local := car.global_transform.basis.inverse() * car.linear_velocity
				_max_sideslip = maxf(_max_sideslip, absf(rad_to_deg(atan2(local.x, local.z))))
			if t > settings.circle_time:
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
		_pedal = maxf(_pedal - settings.pedal_release_rate * delta, settings.pedal_min)
	else:
		_pedal = minf(_pedal + settings.pedal_press_rate * delta, 1.0)
	return _pedal


## Starts phase [param name].
func _next(name: String) -> void:
	_phase = name
	_pedal = 1.0
	_phase_start = _time


## Prints the report and quits with code 0 when every check passes, 1 otherwise.
func _finish() -> void:
	var top: float = _results.get("speed_after_30s_kmh", 0.0)
	var s := settings
	var checks := {
		"no NaN or infinite value": not _broken,
		"0-100 km/h under %s s" % s.max_0_100: _results.get("0_100_s", INF) < s.max_0_100,
		"top speed %s-%s km/h" % [s.min_top_speed, s.max_top_speed]: top > s.min_top_speed and top < s.max_top_speed,
		"stops from top speed within %s m" % s.max_braking_distance: _results.get("braking_distance_m", INF) < s.max_braking_distance,
		"still at rest (below %s m/s)" % s.max_rest_drift: _results.get("rest_drift_ms", INF) < s.max_rest_drift,
		"circle at %s km/h above %s g" % [s.circle_speed, s.min_circle_g]: _results.get("circle_lateral_g", 0.0) > s.min_circle_g,
		"no spin in the circle (sideslip below %s°)" % s.max_circle_sideslip: _results.get("circle_max_sideslip_deg", INF) < s.max_circle_sideslip,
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
