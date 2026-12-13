class_name Wheel
extends RefCounted
## State of one wheel: suspension, spin and tyre forces, plus its visual nodes.

## Wheel node of the car model (spins around its X axis).
var node: Node3D
## Upright node of the car model (steers around Y, moves with the suspension).
var upright: Node3D
## Rest position of the upright, in its parent's space.
var upright_rest := Vector3.ZERO
## Name of the axle ("F", "R", "F2"…).
var axle := ""
## +1 for a left wheel, -1 for a right wheel.
var side := 1.0
## Wheel center at static ride height, in the car's local space.
var center := Vector3.ZERO
## Tyre radius, in m.
var radius := 0.33
## Tyre width, in m.
var width := 0.3
## The wheel turns with the steering.
var steers := false
## The engine drives this wheel.
var driven := false
## The wheel is on a front axle.
var front := false

## Spring rate, in N/m.
var spring_rate := 0.0
## Damper rate, in N·s/m.
var damper_rate := 0.0
## Spring compression at static ride height, in m.
var static_compression := 0.0
## Inertia of the wheel alone, in kg·m².
var inertia := 1.0
## Maximum brake torque, in N·m.
var brake_torque := 0.0

## Current spring compression, in m (0 = fully extended).
var compression := 0.0
## Spring compression at the previous step, in m.
var previous_compression := 0.0
## The tyre touches the ground.
var contact := false
## Contact point, in global space.
var contact_point := Vector3.ZERO
## Ground normal at the contact point.
var contact_normal := Vector3.UP
## Vertical load on the tyre, in N.
var load := 0.0
## Spin rate, in rad/s (positive rolls forward).
var spin := 0.0
## Accumulated spin angle for the visual wheel, in rad.
var spin_angle := 0.0
## Current steering angle, in rad (positive turns left).
var steer_angle := 0.0
## Longitudinal slip ratio.
var slip_ratio := 0.0
## Slip angle, in rad.
var slip_angle := 0.0
## Speed at which the contact patch slides over the ground, in m/s (wheelspin,
## lock and sideways slide together): drives the tyre smoke and squeal.
var slip_speed := 0.0
## Tyre force: x along the heading, y sideways, in N.
var tyre_force := Vector2.ZERO
