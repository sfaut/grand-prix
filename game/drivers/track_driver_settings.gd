class_name TrackDriverSettings
extends Resource
## Settings of the computer driver: how it steers, how fast it takes the corners and
## how it doses the pedals. A weaker driver is a file with less optimal values.
##
## The values live in settings/ai_driver.tres; docs/implementation.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Steering")
## Look-ahead of the steering at a standstill, in m.
@export var aim_base := 0.0
## Extra steering look-ahead, in time of travel at the current speed, in s.
@export var aim_time := 0.0

@export_group("Speed")
## Lateral acceleration the driver allows itself in corners, in m/s².
@export var corner_grip := 0.0
## Deceleration the driver counts on to slow down before a corner, in m/s².
@export var braking := 0.0
## Speed the driver never exceeds, in m/s.
@export var max_speed := 0.0
## Distance between the curvature probes ahead, in m.
@export var probe_step := 0.0
## Distance probed beyond the braking distance, in m.
@export var horizon_extra := 0.0
## Brake pedal per m/s above the target speed, in per m/s.
@export var brake_gain := 0.0

@export_group("Pedals")
## Slip ratio beyond which the driver eases off a pedal (spin or lock).
@export var traction_slip := 0.0
## How fast the driver eases off a pedal, in full travel per second.
@export var pedal_release_rate := 0.0
## How fast the driver presses a pedal again, in full travel per second.
@export var pedal_press_rate := 0.0
## Lowest pedal position the driver eases off to.
@export var pedal_min := 0.0
