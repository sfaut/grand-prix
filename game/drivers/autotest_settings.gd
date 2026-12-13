class_name AutotestSettings
extends Resource
## Settings of the autotest: how the scripted driver drives each phase, and the
## thresholds of its checks.
##
## The values live in settings/autotest.tres; docs/implementation.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Pedals")
## Slip ratio beyond which the driver eases off a pedal (spin or lock).
@export var traction_slip := 0.0
## How fast the driver eases off a pedal, in full travel per second.
@export var pedal_release_rate := 0.0
## How fast the driver presses a pedal again, in full travel per second.
@export var pedal_press_rate := 0.0
## Lowest pedal position the driver eases off to.
@export var pedal_min := 0.0

@export_group("Phases")
## Time at rest before the run starts, in s.
@export var settle_time := 0.0
## Duration of the full-throttle phase, in s.
@export var accelerate_time := 0.0
## Speed at which the braking phase counts as stopped, in m/s.
@export var stop_speed := 0.0
## Duration of the rest phase, in s.
@export var rest_time := 0.0
## Time into the rest phase before the drift is measured, in s.
@export var rest_settle := 0.0
## Target speed of the circle phase, in km/h.
@export var circle_speed := 0.0
## Steering held during the circle phase (-1 to 1, + to the right).
@export var circle_steer := 0.0
## Throttle per km/h below the circle speed, in per km/h.
@export var circle_throttle_gain := 0.0
## Brake per km/h above the circle speed, in per km/h.
@export var circle_brake_gain := 0.0
## Share of the throttle kept while the driven wheels spin in the circle.
@export var circle_spin_throttle := 0.0
## Time into the circle phase when the measurements start, in s.
@export var circle_measure_start := 0.0
## Duration of the circle phase, in s.
@export var circle_time := 0.0

@export_group("Checks")
## Slowest 0-100 km/h time accepted, in s.
@export var max_0_100 := 0.0
## Lowest speed accepted after the full-throttle phase, in km/h.
@export var min_top_speed := 0.0
## Highest speed accepted after the full-throttle phase, in km/h.
@export var max_top_speed := 0.0
## Longest stop from top speed accepted, in m.
@export var max_braking_distance := 0.0
## Fastest drift accepted at rest, in m/s.
@export var max_rest_drift := 0.0
## Lowest lateral acceleration accepted in the circle, in g.
@export var min_circle_g := 0.0
## Largest body sideslip accepted in the circle, in degrees.
@export var max_circle_sideslip := 0.0
