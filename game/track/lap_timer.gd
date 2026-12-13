class_name LapTimer
extends Node
## Times a car's laps on a track.
##
## Follows the car's distance along the lap every physics step. A lap counts
## when the car crosses the start line going forward after covering most of
## the lap; the first crossing starts the timing. A reset (the car jumps
## along the track) voids the lap under way: it is still timed, but not kept
## as last or best.

## Share of the lap the car must cover between two crossings for a lap to count.
const MIN_COVERAGE := 0.9
## A move along the track longer than this in one step is a jump (reset), in m.
const JUMP := 30.0

## The car to time.
@export var car: Car
## The track it laps.
@export var track: FigureEightTrack

## Completed laps.
var laps := 0
## Time of the lap under way, in s (0 before the first crossing).
var current := 0.0
## Time of the last completed valid lap, in s (0 if none).
var last := 0.0
## Best valid lap time, in s (0 if none).
var best := 0.0
## The lap under way is timed: the car has crossed the start line once.
var running := false
## The lap under way counts (no reset since it started).
var valid := true

## Distance along the lap of the car, in m (negative before the first search).
var _s := -1.0
## Forward distance covered since the last crossing, in m.
var _covered := 0.0


func _physics_process(delta: float) -> void:
	if car == null or track == null:
		return
	var s := track.nearest_s(car.global_position, _s)
	if _s < 0.0:
		_s = s
		return
	var half := track.length * 0.5
	var moved := fposmod(s - _s + half, track.length) - half
	if absf(moved) > JUMP:
		valid = false
		moved = 0.0
	if running:
		current += delta
	_covered += moved
	# Crossing forward: the distance wraps from the end of the lap to its start.
	if moved > 0.0 and s < _s:
		if running and _covered > MIN_COVERAGE * track.length:
			laps += 1
			if valid:
				last = current
				best = current if best == 0.0 else minf(best, current)
		if not running or _covered > MIN_COVERAGE * track.length:
			running = true
			current = 0.0
			valid = true
			_covered = 0.0
	_s = s


## Formats a time in s as m:ss.cc ("-:--.--" for 0).
static func format(seconds: float) -> String:
	if seconds <= 0.0:
		return "-:--.--"
	var minutes := int(seconds / 60.0)
	return "%d:%05.2f" % [minutes, seconds - minutes * 60.0]
