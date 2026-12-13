class_name CarControls
extends RefCounted
## Driver commands for one car, filled by the player or by an AI driver.
##
## The car reads these values once per physics step; whoever drives the car
## only writes them. This keeps inputs separate from the race state.

## Throttle pedal, 0 to 1.
var throttle := 0.0
## Brake pedal, 0 to 1.
var brake := 0.0
## Steering, -1 (full left) to 1 (full right).
var steer := 0.0
## Requests a reset of the car onto its spawn point.
var reset := false
