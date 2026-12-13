class_name PhysicsSettings
extends Resource
## General settings of the vehicle physics, shared by every car: suspension
## limits and numerical details. The values live in
## physics_settings.tres; what each one does, and why it has its value, is in
## docs/implementation.md (the editor drops comments from a .tres when it saves
## it). The defaults here are neutral on purpose: the editor leaves out of a
## .tres every value equal to its default, and the file must hold them all.

@export_group("Suspension")
## Distance from the suspension anchor to the wheel center at static ride
## height, in m. The anchor sits above the wheel, inside the body.
@export var anchor_height := 0.0
## Upward wheel travel from static ride height before the bump stop, in m.
@export var bump_travel := 0.0
## Bump stop stiffness, as a multiple of the spring rate.
@export var bump_stiffness := 0.0
## Largest upward wheel travel from static ride height, bump stop included, in m.
## A ray that finds the ground higher (a wheel over a kerb or a rail) is
## clamped here: anything higher is for the body and wheel collision shapes.
@export var max_travel := 0.0
## Damper speed limit, in m/s: a real damper saturates, and a ray jumping onto
## an obstacle would otherwise read as an enormous speed in a single step.
@export var max_damper_speed := 0.0

@export_group("Collision")
## Clearance between the bottom of a wheel and its collision box, in m: more
## than max_travel, so the boxes never touch flat ground.
@export var wheel_box_clearance := 0.0

@export_group("Numerics")
## Step used to estimate how fast the tyre force changes with wheel spin, in rad/s.
@export var spin_epsilon := 0.0
