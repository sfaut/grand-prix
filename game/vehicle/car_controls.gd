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
## Gearbox mode: automatic (the car shifts) or manual (the driver shifts).
var automatic := true
## Requests a shift up or down, read once by the car. In a manual gearbox they
## change gear; at a stop, in either mode, shifting down from first engages
## reverse and shifting up from reverse engages first.
var shift_up := false
var shift_down := false
