class_name RaceSettings
extends Resource
## Settings of a session on a circuit: where the car starts and how laps count.
##
## The values live in settings/race.tres; docs/implementation.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Start")
## Distance along the lap where the car starts, negative behind the start line,
## in m.
@export var spawn_distance := 0.0

@export_group("Lap timing")
## Share of the lap the car must cover between two crossings of the line for a
## lap to count.
@export var lap_min_coverage := 0.0
## A move along the track longer than this in one step is a reset, which voids
## the lap, in m.
@export var lap_jump := 0.0
