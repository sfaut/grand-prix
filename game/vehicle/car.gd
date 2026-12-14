class_name Car
extends RigidBody3D
## Single-seater driven by a custom vehicle model.
##
## Godot's physics engine only integrates the body and handles collisions:
## suspension, tyres, drivetrain and aerodynamics are computed here at each
## physics step (240 Hz, see project settings) and applied as forces. One ray
## per wheel finds the ground. Wheel layout is read from the car model's glTF
## extras (parts of type "wheel"), so any car exported by the configurator,
## six-wheelers included, drives without code changes.

## Physical parameters of the car: its setup file (settings/cars/<car>.tres).
@export var setup: CarSetup
## General settings of the vehicle physics, shared by every car.
@export var physics: PhysicsSettings = preload("res://settings/physics.tres")
## The car model instance (the configurator's .glb).
@export var model_path: NodePath = ^"Model"

## Commands for this car, written by its driver (player or AI).
var controls := CarControls.new()
## Wheels, in the order they appear in the model.
var wheels: Array[Wheel] = []
## Current gear: -1 reverse, 1 and up forward.
var gear := 1
## Engine speed, in rpm.
var rpm := 0.0
## Engine torque at the crankshaft, in N·m.
var engine_torque := 0.0
## Speed along the car's heading, in m/s (negative when reversing).
var speed := 0.0
## Total aerodynamic downforce, in N.
var downforce := 0.0

## Average longitudinal position of the front wheels, in the car's local space.
var _front_z := 0.0
## Average longitudinal position of the rear wheels, in the car's local space.
var _rear_z := 0.0
## Where the car goes back on reset.
var _spawn := Transform3D.IDENTITY
## Optional placement for a reset: called with the car's position, returns the
## transform to reset to (a track gives the nearest point of its road). When
## unset, a reset goes back to the spawn point.
var reset_provider: Callable
## The clutch slips: the car is starting, with the engine held at a speed set by
## the throttle until the wheels catch up.
var _clutch_slipping := true
## Time left in the gear change under way, in s (0 when not shifting).
var _shift_timer := 0.0
## Gear being engaged by the change under way.
var _next_gear := 1
## Average radius of the driven wheels, in m.
var _driven_radius := 0.33


func _ready() -> void:
	assert(setup != null, "The car needs a setup file (settings/cars/<car>.tres).")
	mass = setup.mass
	inertia = setup.inertia
	can_sleep = false
	# The default damping would act as a large hidden drag: drag, rolling
	# resistance and tyre forces are modeled explicitly instead.
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.0
	_build_wheels()
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, setup.cg_height, lerpf(_rear_z, _front_z, setup.front_weight))
	_spawn = global_transform


func _physics_process(delta: float) -> void:
	if controls.reset:
		controls.reset = false
		reset_to_spawn()
	var xf := global_transform
	speed = linear_velocity.dot(xf.basis.z)
	_update_gearbox(delta)
	_update_suspension(xf, delta)
	_update_tyres(xf, delta)
	_apply_aerodynamics(xf)
	_update_visuals(delta)


## Moves the car to the given transform, at rest, and makes it the spawn point.
func place(xf: Transform3D) -> void:
	_spawn = xf
	_reset_to(xf)


## Puts the car back at rest, in first gear: on the road near its position when
## reset_provider is set, otherwise on its spawn point.
func reset_to_spawn() -> void:
	_reset_to(reset_provider.call(global_position) if reset_provider.is_valid() else _spawn)


## Puts the car at rest on the given transform, in first gear.
func _reset_to(xf: Transform3D) -> void:
	global_transform = xf
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	gear = 1
	_shift_timer = 0.0
	for w in wheels:
		w.spin = 0.0


## Finds the wheels in the model and derives their suspension settings.
func _build_wheels() -> void:
	var model := get_node(model_path)
	for node in model.find_children("Wheel_*", "Node3D", true, false):
		var extras: Dictionary = node.get_meta(&"extras", {})
		if extras.get("part", "") != "wheel":
			continue
		var w := Wheel.new()
		w.node = node
		w.upright = node.get_parent() as Node3D
		w.upright_rest = w.upright.position
		w.axle = str(extras.get("axle", ""))
		w.side = 1.0 if extras.get("side", "L") == "L" else -1.0
		w.center = to_local(node.global_position)
		w.radius = float(extras.get("radius", 0.33))
		w.width = float(extras.get("width", 0.3))
		w.steers = bool(extras.get("steer", false))
		w.driven = bool(extras.get("driven", false))
		w.front = w.center.z > 0.0
		wheels.append(w)
		_add_wheel_box(w)

	var fronts := wheels.filter(func(w: Wheel) -> bool: return w.front)
	var rears := wheels.filter(func(w: Wheel) -> bool: return not w.front)
	_front_z = _average_z(fronts)
	_rear_z = _average_z(rears)
	var driven_wheels := wheels.filter(func(w: Wheel) -> bool: return w.driven)
	if not driven_wheels.is_empty():
		_driven_radius = 0.0
		for w: Wheel in driven_wheels:
			_driven_radius += w.radius / driven_wheels.size()
	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	for w in wheels:
		var share := setup.front_weight / fronts.size() if w.front else (1.0 - setup.front_weight) / rears.size()
		var static_load := setup.mass * gravity * share
		w.spring_rate = setup.spring_rate_front if w.front else setup.spring_rate_rear
		w.static_compression = static_load / w.spring_rate
		w.compression = w.static_compression
		w.previous_compression = w.compression
		w.damper_rate = 2.0 * setup.damping_ratio * sqrt(w.spring_rate * static_load / gravity)
		w.inertia = setup.wheel_inertia_front if w.front else setup.wheel_inertia_rear
		w.brake_torque = setup.brake_torque_front if w.front else setup.brake_torque_rear


## Adds a collision box around a wheel, raised off the ground: the suspension
## rays carry the car, the box only keeps the wheel out of walls and rails.
func _add_wheel_box(w: Wheel) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(w.width, 2.0 * w.radius - physics.wheel_box_clearance, 1.8 * w.radius)
	var shape := CollisionShape3D.new()
	shape.name = "WheelBox_" + w.node.name.trim_prefix("Wheel_")
	shape.shape = box
	shape.position = w.center + Vector3.UP * physics.wheel_box_clearance * 0.5
	add_child(shape)


## Average local Z of [param group] wheels.
func _average_z(group: Array) -> float:
	var total := 0.0
	for w: Wheel in group:
		total += w.center.z
	return total / maxi(group.size(), 1)


## Gearbox: automatic or manual (controls.automatic), with reverse engaged
## only on request, at a stop.
func _update_gearbox(delta: float) -> void:
	var up := controls.shift_up
	var down := controls.shift_down
	controls.shift_up = false
	controls.shift_down = false
	if _shift_timer > 0.0:
		_shift_timer -= delta
		if _shift_timer <= 0.0:
			gear = _next_gear
		return
	var stopped := absf(speed) < physics.stop_speed
	# Reverse and back, at a stop only, in either mode.
	if stopped and down and gear == 1:
		gear = -1
		return
	if gear < 0:
		if up and stopped:
			gear = 1
		return
	if not controls.automatic:
		if up and gear < setup.gear_ratios.size():
			_start_shift(gear + 1)
		# A downshift that would send the engine past its rev limiter is
		# refused, as a real gearbox control does.
		elif down and gear > 1 and road_rpm(gear - 1) < setup.redline_rpm:
			_start_shift(gear - 1)
		return
	# Decisions use the road speed, as a driver would: spinning wheels raise
	# the engine speed without the car going faster, and shifting up on them
	# would leave the car in a gear far too long for its speed.
	if gear < setup.gear_ratios.size() and road_rpm(gear) > setup.upshift_rpm:
		_start_shift(gear + 1)
	elif gear > 1 and road_rpm(gear) < setup.downshift_rpm and road_rpm(gear - 1) < setup.upshift_rpm:
		_start_shift(gear - 1)


## Engine speed that the car's road speed gives in forward gear [param g] when
## the driven wheels grip, in rpm.
func road_rpm(g: int) -> float:
	return absf(speed) / _driven_radius * setup.gear_ratios[g - 1] * setup.final_drive * 60.0 / TAU


## Starts a change to gear [param g]: it engages after shift_time.
func _start_shift(g: int) -> void:
	_next_gear = g
	_shift_timer = setup.shift_time


## Distance between the front and rear axles, in m.
func wheelbase() -> float:
	return _front_z - _rear_z


## A gear change is under way (the drive is cut).
func is_shifting() -> bool:
	return _shift_timer > 0.0


## Overall ratio from engine to wheels, negative in reverse.
func _total_ratio() -> float:
	if gear < 0:
		return -setup.reverse_ratio * setup.final_drive
	return setup.gear_ratios[gear - 1] * setup.final_drive


## Casts one ray per wheel and computes the vertical load on each tyre.
func _update_suspension(xf: Transform3D, delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var up := xf.basis.y
	for w in wheels:
		var anchor := xf * (w.center + Vector3.UP * physics.anchor_height)
		var reach := physics.anchor_height + setup.droop + w.radius
		var query := PhysicsRayQueryParameters3D.create(anchor, anchor - up * reach)
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		w.previous_compression = w.compression
		w.contact = not hit.is_empty()
		if w.contact:
			var length := anchor.distance_to(hit.position) - w.radius
			w.compression = minf(w.static_compression + physics.anchor_height - length, w.static_compression + physics.max_travel)
			w.contact_point = hit.position
			w.contact_normal = hit.normal
		else:
			w.compression = w.static_compression - setup.droop

	for w in wheels:
		if not w.contact:
			w.load = 0.0
			continue
		var velocity := clampf((w.compression - w.previous_compression) / delta, -physics.max_damper_speed, physics.max_damper_speed)
		var force := w.spring_rate * maxf(w.compression, 0.0) + w.damper_rate * velocity
		var bump := w.compression - (w.static_compression + physics.bump_travel)
		if bump > 0.0:
			force += physics.bump_stiffness * w.spring_rate * bump
		w.load = force

	# Anti-roll bars: move load from the less compressed side to the more compressed one.
	for left in wheels:
		if left.side < 0.0:
			continue
		for right in wheels:
			if right.side > 0.0 or right.axle != left.axle:
				continue
			var rate := setup.anti_roll_front if left.front else setup.anti_roll_rear
			var transfer := rate * (left.compression - right.compression)
			left.load += transfer
			right.load -= transfer

	for w in wheels:
		w.load = maxf(w.load, 0.0) if w.contact else 0.0


## Drivetrain, wheel spin and tyre forces.
func _update_tyres(xf: Transform3D, delta: float) -> void:
	var throttle := controls.throttle
	var brake := controls.brake

	var ratio := _total_ratio()
	var driven: Array[Wheel] = []
	var driven_spin := 0.0
	for w in wheels:
		if w.driven:
			driven.append(w)
			driven_spin += w.spin
	driven_spin /= maxi(driven.size(), 1)
	# Clutch: it slips when the wheels would drag the engine below idle, and
	# holds the engine at a speed set by the throttle; it locks again once the
	# wheels reach that speed.
	var wheel_rpm := absf(driven_spin * ratio) * 60.0 / TAU
	var clutch_rpm := setup.idle_rpm + throttle * (setup.launch_rpm - setup.idle_rpm)
	if _clutch_slipping and wheel_rpm >= clutch_rpm:
		_clutch_slipping = false
	elif not _clutch_slipping and wheel_rpm < setup.idle_rpm:
		_clutch_slipping = true
	rpm = clutch_rpm if _clutch_slipping else wheel_rpm
	if rpm >= setup.redline_rpm:
		engine_torque = 0.0
	elif throttle > 0.0:
		engine_torque = throttle * setup.torque_at(rpm)
	else:
		var above_idle := (rpm - setup.idle_rpm) / (setup.redline_rpm - setup.idle_rpm)
		engine_torque = -lerpf(setup.engine_brake_idle, setup.engine_brake, clampf(above_idle, 0.0, 1.0))
	# A slipping clutch with the throttle closed is open (the anti-stall keeps
	# the engine at idle): the engine neither drives nor brakes the wheels.
	if is_shifting() or (_clutch_slipping and throttle <= 0.0):
		engine_torque = 0.0
	var drive_torque := engine_torque * ratio * setup.efficiency / maxi(driven.size(), 1)
	# A slipping clutch decouples the engine's inertia from the wheels.
	var engine_share := 0.0 if _clutch_slipping else setup.engine_inertia * ratio * ratio / maxi(driven.size(), 1)

	var up := xf.basis.y
	var com := xf * center_of_mass
	var steer := -controls.steer * deg_to_rad(setup.max_steer_angle)
	for w in wheels:
		w.steer_angle = steer if w.steers else 0.0
		var torque := drive_torque if w.driven else 0.0
		var wheel_inertia := w.inertia + (engine_share if w.driven else 0.0)
		var brake_torque := brake * w.brake_torque + setup.rolling_resistance * w.load * w.radius
		if w.driven:
			brake_torque += setup.drivetrain_drag
		if not w.contact:
			w.spin = _apply_brake(w.spin + delta * torque / wheel_inertia, brake_torque * delta / wheel_inertia)
			w.slip_ratio = 0.0
			w.slip_speed = 0.0
			w.slip_angle = 0.0
			w.tyre_force = Vector2.ZERO
			continue

		var n := w.contact_normal
		var heading := xf.basis * (Basis(Vector3.UP, w.steer_angle) * Vector3.BACK)
		var forward := (heading - n * heading.dot(n)).normalized()
		var lateral := n.cross(forward)
		var velocity := linear_velocity + angular_velocity.cross(w.contact_point - com)
		var vx := velocity.dot(forward)
		var vy := velocity.dot(lateral)
		var reference := maxf(absf(vx), setup.slip_speed_floor)
		var slip_tan := vy / reference

		# Wheel spin, integrated implicitly: the tyre force reacts so fast to
		# spin that an explicit step would oscillate.
		var force := TyreModel.force((w.spin * w.radius - vx) / reference, slip_tan, w.load, w.width, setup)
		var nudged := TyreModel.force(((w.spin + physics.spin_epsilon) * w.radius - vx) / reference, slip_tan, w.load, w.width, setup)
		var stiffness := maxf((nudged.x - force.x) / physics.spin_epsilon, 0.0) * w.radius
		var effective := wheel_inertia + delta * stiffness
		var spin := w.spin + delta * (torque - force.x * w.radius) / effective
		w.spin = _apply_brake(spin, brake_torque * delta / effective)

		w.slip_ratio = (w.spin * w.radius - vx) / reference
		w.slip_angle = atan(slip_tan)
		w.slip_speed = Vector2(w.spin * w.radius - vx, vy).length()
		w.tyre_force = TyreModel.force(w.slip_ratio, slip_tan, w.load, w.width, setup)
		var total := forward * w.tyre_force.x + lateral * w.tyre_force.y + up * w.load
		apply_force(total, w.contact_point - xf.origin)


## Slows [param spin] by at most [param step] without reversing it.
func _apply_brake(spin: float, step: float) -> float:
	if absf(spin) <= step:
		return 0.0
	return spin - signf(spin) * step


## Downforce on each axle and drag at the center of mass.
func _apply_aerodynamics(xf: Transform3D) -> void:
	var dynamic_pressure := 0.5 * setup.air_density * speed * speed
	downforce = dynamic_pressure * setup.lift_area
	var down := -xf.basis.y
	var front_point := xf.basis * Vector3(0.0, 0.1, _front_z)
	var rear_point := xf.basis * Vector3(0.0, 0.1, _rear_z)
	apply_force(down * downforce * setup.aero_front_share, front_point)
	apply_force(down * downforce * (1.0 - setup.aero_front_share), rear_point)
	var air_speed := linear_velocity.length()
	if air_speed > 0.1:
		var drag := 0.5 * setup.air_density * setup.drag_area * air_speed * air_speed
		apply_force(-linear_velocity / air_speed * drag, xf.basis * center_of_mass)


## Moves the model's uprights and wheels: suspension travel, steering, spin.
func _update_visuals(delta: float) -> void:
	for w in wheels:
		var travel := clampf(w.compression - w.static_compression, -setup.droop, physics.bump_travel)
		w.upright.position = w.upright_rest + Vector3.UP * travel
		w.upright.rotation.y = w.steer_angle
		w.spin_angle = fmod(w.spin_angle + w.spin * delta, TAU)
		w.node.rotation.x = w.spin_angle
