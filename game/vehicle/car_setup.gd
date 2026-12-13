class_name CarSetup
extends Resource
## Physical parameters of a car: mass, suspension, tyres, engine, brakes, aero.
##
## Geometry (wheel positions, radii, steering and driven axles) comes from the
## car's .glb, exported by the car configurator. Every figure here is a
## starting assumption, to tune while driving.

@export_group("Body")
## Total mass with driver and fuel, in kg.
@export var mass := 600.0
## Share of the weight carried by the front axle (0 to 1).
@export var front_weight := 0.45
## Height of the center of mass above the ground, in m.
@export var cg_height := 0.28
## Principal moments of inertia in kg·m²: pitch (X), yaw (Y), roll (Z).
@export var inertia := Vector3(1000.0, 1100.0, 180.0)

@export_group("Suspension")
## Front wheel rate, in N/m.
@export var spring_rate_front := 150000.0
## Rear wheel rate, in N/m.
@export var spring_rate_rear := 170000.0
## Damping as a fraction of critical damping for one corner.
@export var damping_ratio := 0.45
## Front anti-roll bar rate, in N per m of left-right travel difference.
@export var anti_roll_front := 40000.0
## Rear anti-roll bar rate, in N per m of left-right travel difference.
@export var anti_roll_rear := 30000.0
## Droop available below the static ride height, in m.
@export var droop := 0.05

@export_group("Tyres")
## Peak friction coefficient at nominal load.
@export var grip := 1.7
## Loss of friction coefficient per unit of load above nominal (load sensitivity):
## a loaded tyre grips less per newton, which is what makes weight transfer count.
@export var load_sensitivity := 0.1
## Nominal load of a tyre of reference_width, in N.
@export var nominal_load := 3000.0
## Tyre width at which nominal_load applies, in m. A wider tyre spreads its load
## over a larger contact patch: its nominal load grows with its width, so it
## loses less grip to load (the wide rear tyres of a single-seater).
@export var reference_width := 0.3
## Slip ratio at peak longitudinal force.
@export var peak_slip_ratio := 0.10
## Tangent of the slip angle at peak lateral force.
@export var peak_slip_angle := 0.10
## Shape factor of the longitudinal force curve: higher drops more past the
## peak. 1.4 keeps 81 % of the peak force when spinning or locked.
@export var tyre_shape_longitudinal := 1.4
## Shape factor of the lateral force curve. 1.25 keeps 92 % of the peak force
## in a full slide: a sliding tyre still holds the car well sideways.
@export var tyre_shape_lateral := 1.25
## Rolling resistance coefficient: resisting force as a share of the load.
@export var rolling_resistance := 0.015
## Speed below which slips are computed against this floor, in m/s (avoids
## dividing by a near-zero speed).
@export var slip_speed_floor := 5.0

@export_group("Steering")
## Steering angle of the front wheels at full lock, in degrees.
@export var max_steer_angle := 20.0

@export_group("Engine and gearbox")
## Torque curve: (rpm, N·m) points, by increasing rpm.
## A racing engine is weak low in its rev range: about 30 % of its peak torque
## at 3 000 rpm, 60 % at 6 000.
@export var torque_curve := PackedVector2Array([
	Vector2(3000, 110), Vector2(6000, 220), Vector2(9000, 320),
	Vector2(11500, 370), Vector2(13500, 355), Vector2(14500, 320),
])
## Idle speed, in rpm.
@export var idle_rpm := 3000.0
## Engine speed held by the slipping clutch when starting with full throttle, in
## rpm (idle with the throttle closed, in proportion in between).
@export var launch_rpm := 8000.0
## Rev limiter, in rpm.
@export var redline_rpm := 14500.0
## Engine braking torque with the throttle closed, in N·m.
@export var engine_brake := 50.0
## Rotating inertia of the engine, in kg·m².
@export var engine_inertia := 0.15
## Forward gear ratios, first gear first.
@export var gear_ratios := PackedFloat32Array([2.93, 2.2, 1.75, 1.45, 1.22, 1.05])
## Reverse gear ratio.
@export var reverse_ratio := 3.0
## Final drive ratio.
@export var final_drive := 5.4
## Drivetrain efficiency (0 to 1).
@export var efficiency := 0.9
## Automatic gearbox: shift up when the road speed would put the engine above
## this speed in the current gear, in rpm (see Car._update_gearbox).
@export var upshift_rpm := 13800.0
## Automatic gearbox: shift down when the road speed would put the engine below
## this speed in the current gear, in rpm.
@export var downshift_rpm := 7500.0
## Duration of a gear change, in s: the drive is cut meanwhile, as on a
## sequential racing gearbox.
@export var shift_time := 0.06

@export_group("Wheels and brakes")
## Front wheel inertia (wheel, tyre, brake), in kg·m².
@export var wheel_inertia_front := 0.9
## Rear wheel inertia (wheel, tyre, brake), in kg·m².
@export var wheel_inertia_rear := 1.2
## Maximum brake torque of one front wheel, in N·m.
@export var brake_torque_front := 2600.0
## Maximum brake torque of one rear wheel, in N·m.
@export var brake_torque_rear := 1900.0

@export_group("Aerodynamics")
## Lift coefficient times frontal area (downforce), in m².
@export var lift_area := 3.0
## Drag coefficient times frontal area, in m².
@export var drag_area := 1.1
## Share of the downforce on the front axle (0 to 1).
@export var aero_front_share := 0.45
## Air density, in kg/m³.
@export var air_density := 1.225


## Returns the engine torque at [param rpm], interpolated on [member torque_curve].
func torque_at(rpm: float) -> float:
	var points := torque_curve
	if rpm <= points[0].x:
		return points[0].y
	for i in range(1, points.size()):
		if rpm <= points[i].x:
			var a := points[i - 1]
			var b := points[i]
			return lerpf(a.y, b.y, (rpm - a.x) / (b.x - a.x))
	return points[points.size() - 1].y
