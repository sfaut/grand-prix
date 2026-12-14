class_name CarSetup
extends Resource
## Physical parameters of a car: mass, suspension, tyres, engine, brakes, aero.
##
## Geometry (wheel positions, radii, steering and driven axles) comes from the
## car's .glb, exported by the car configurator. The values of each car live
## in its own file, settings/cars/<car>.tres, which a team tunes; what each
## parameter does is documented here and in settings/README.md (the editor
## drops comments from a .tres when it saves it). The defaults here are
## neutral on purpose: the editor leaves out of a .tres every value equal to
## its default, and the file must hold them all.

@export_group("Body")
## Total mass with driver and fuel, in kg.
@export var mass := 0.0
## Share of the weight carried by the front axle (0 to 1).
@export var front_weight := 0.0
## Height of the center of mass above the ground, in m.
@export var cg_height := 0.0
## Principal moments of inertia in kg·m²: pitch (X), yaw (Y), roll (Z).
@export var inertia := Vector3.ZERO

@export_group("Suspension")
## Front wheel rate, in N/m.
@export var spring_rate_front := 0.0
## Rear wheel rate, in N/m.
@export var spring_rate_rear := 0.0
## Damping as a fraction of critical damping for one corner.
@export var damping_ratio := 0.0
## Front anti-roll bar rate, in N per m of left-right travel difference.
@export var anti_roll_front := 0.0
## Rear anti-roll bar rate, in N per m of left-right travel difference.
@export var anti_roll_rear := 0.0
## Droop available below the static ride height, in m.
@export var droop := 0.0

@export_group("Tyres")
## Peak friction coefficient at nominal load.
@export var grip := 0.0
## Loss of friction coefficient per unit of load above nominal (load sensitivity):
## a loaded tyre grips less per newton, which is what makes weight transfer count.
@export var load_sensitivity := 0.0
## Nominal load of a tyre of reference_width, in N.
@export var nominal_load := 0.0
## Tyre width at which nominal_load applies, in m. A wider tyre spreads its load
## over a larger contact patch: its nominal load grows with its width, so it
## loses less grip to load (the wide rear tyres of a single-seater).
@export var reference_width := 0.0
## Slip ratio at peak longitudinal force.
@export var peak_slip_ratio := 0.0
## Tangent of the slip angle at peak lateral force.
@export var peak_slip_angle := 0.0
## Shape factor of the longitudinal force curve: higher drops more past the
## peak. 1.4 keeps 81 % of the peak force when spinning or locked.
@export var tyre_shape_longitudinal := 0.0
## Shape factor of the lateral force curve. 1.25 keeps 92 % of the peak force
## in a full slide: a sliding tyre still holds the car well sideways.
@export var tyre_shape_lateral := 0.0
## Rolling resistance coefficient: resisting force as a share of the load.
@export var rolling_resistance := 0.0
## Speed below which slips are computed against this floor, in m/s (avoids
## dividing by a near-zero speed).
@export var slip_speed_floor := 0.0

@export_group("Steering")
## Steering angle of the front wheels at full lock, in degrees.
@export var max_steer_angle := 0.0

@export_group("Engine and gearbox")
## Torque curve: (rpm, N·m) points, by increasing rpm.
## A racing engine is weak low in its rev range: about 30 % of its peak torque
## at 3 000 rpm, 60 % at 6 000.
@export var torque_curve := PackedVector2Array()
## Idle speed, in rpm.
@export var idle_rpm := 0.0
## Engine speed held by the slipping clutch when starting with full throttle, in
## rpm (idle with the throttle closed, in proportion in between).
@export var launch_rpm := 0.0
## Rev limiter, in rpm.
@export var redline_rpm := 0.0
## Engine braking torque with the throttle closed, at idle and at the rev
## limiter, in N·m: the engine's friction and pumping losses, which grow with
## its speed (linear in between).
@export var engine_brake_idle := 0.0
@export var engine_brake := 0.0
## Rotating inertia of the engine, in kg·m².
@export var engine_inertia := 0.0
## Forward gear ratios, first gear first.
@export var gear_ratios := PackedFloat32Array()
## Reverse gear ratio.
@export var reverse_ratio := 0.0
## Final drive ratio.
@export var final_drive := 0.0
## Drivetrain efficiency (0 to 1).
@export var efficiency := 0.0
## Drag of the gearbox and differential at each driven wheel, in N·m: it keeps
## slowing a coasting car once the engine has stopped braking.
@export var drivetrain_drag := 0.0
## Automatic gearbox: shift up when the road speed would put the engine above
## this speed in the current gear, in rpm (see Car._update_gearbox).
@export var upshift_rpm := 0.0
## Automatic gearbox: shift down when the road speed would put the engine below
## this speed in the current gear, in rpm.
@export var downshift_rpm := 0.0
## Duration of a gear change, in s: the drive is cut meanwhile, as on a
## sequential racing gearbox.
@export var shift_time := 0.0

@export_group("Wheels and brakes")
## Front wheel inertia (wheel, tyre, brake), in kg·m².
@export var wheel_inertia_front := 0.0
## Rear wheel inertia (wheel, tyre, brake), in kg·m².
@export var wheel_inertia_rear := 0.0
## Maximum brake torque of one front wheel, in N·m.
@export var brake_torque_front := 0.0
## Maximum brake torque of one rear wheel, in N·m.
@export var brake_torque_rear := 0.0

@export_group("Aerodynamics")
## Lift coefficient times frontal area (downforce), in m².
@export var lift_area := 0.0
## Drag coefficient times frontal area, in m².
@export var drag_area := 0.0
## Share of the downforce on the front axle (0 to 1).
@export var aero_front_share := 0.0
## Air density, in kg/m³.
@export var air_density := 0.0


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
