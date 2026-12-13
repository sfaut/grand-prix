class_name Minimap
extends Control
## Map of the track seen from above, with the car on it.
##
## Two modes, switched with the "toggle_minimap" action (M, or the gamepad's
## D-pad up): fixed, the whole track north-up; rotating, centered on the car
## with its heading pointing up. On the map, the car's left is the screen's
## left: screen x is −world x and screen y is −world z. The raised part of
## the road is drawn last, outlined, so the bridge reads as passing over.

## The track to draw.
@export var track: FigureEightTrack
## The car to show.
@export var car: Car
## Rotating mode (centered on the car, heading up) instead of fixed.
@export var rotating := false
## Distance from the car to the edge of the map in rotating mode, in m.
@export var rotating_range := 450.0
## Road height above which a stretch is drawn as raised, in m.
@export var raised_height := 1.0

## Background color.
const BACKGROUND := Color(0.05, 0.06, 0.07, 0.78)
## Road color.
const ROAD := Color(0.78, 0.8, 0.82)
## Outline of the raised road.
const OUTLINE := Color(0.05, 0.06, 0.07)
## Car marker color.
const CAR := Color(0.95, 0.76, 0.19)
## Road line width, in px.
const ROAD_WIDTH := 4.0
## Distance between the points of the drawn road, in m.
const POINT_STEP := 8.0

## Road points (x, z) and their heights, every POINT_STEP meters.
var _points := PackedVector2Array()
var _heights := PackedFloat32Array()


func _ready() -> void:
	clip_contents = true
	if track:
		var count := int(track.length / POINT_STEP)
		for i in count + 1:
			var p := track.point_at(i * track.length / count)
			_points.append(Vector2(p.x, p.z))
			_heights.append(p.y)


func _process(_delta: float) -> void:
	if InputMap.has_action(&"toggle_minimap") and Input.is_action_just_pressed(&"toggle_minimap"):
		rotating = not rotating
	queue_redraw()


func _draw() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(6)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	if _points.is_empty():
		return
	var to_map := _world_to_map()
	# Ground-level road, then the raised stretches over it.
	for raised in [false, true]:
		for i in _points.size() - 1:
			var high := minf(_heights[i], _heights[i + 1]) > raised_height
			if high != raised:
				continue
			var a := to_map * _points[i]
			var b := to_map * _points[i + 1]
			if raised:
				draw_line(a, b, OUTLINE, ROAD_WIDTH + 4.0)
			draw_line(a, b, ROAD, ROAD_WIDTH)
	# Start line: a tick across the road.
	var start := to_map * _points[0]
	var along := (to_map * _points[1] - start).normalized()
	var across := Vector2(-along.y, along.x) * 7.0
	draw_line(start - across, start + across, CAR, 2.0)
	if car:
		var p := car.global_position
		var f := car.global_transform.basis.z
		var center := to_map * Vector2(p.x, p.z)
		var heading := (to_map.basis_xform(Vector2(f.x, f.z))).normalized()
		var side := Vector2(-heading.y, heading.x)
		draw_colored_polygon(PackedVector2Array([
			center + heading * 9.0, center - heading * 6.0 + side * 6.0, center - heading * 6.0 - side * 6.0,
		]), CAR)


## Transform from world (x, z) to map pixels for the current mode.
func _world_to_map() -> Transform2D:
	# World (x, z) to screen axes: x mirrored, z pointing down the screen.
	var flip := Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2.ZERO)
	var radius := minf(size.x, size.y) * 0.5
	if rotating and car:
		var p := car.global_position
		var f := car.global_transform.basis.z
		# Rotate so the car's heading (flipped) points up the screen.
		var heading := flip.basis_xform(Vector2(f.x, f.z))
		var angle := Vector2.UP.angle() - heading.angle()
		var zoom := radius / rotating_range
		return Transform2D(angle, Vector2(zoom, zoom), 0.0, size * 0.5) * flip * Transform2D(0.0, -Vector2(p.x, p.z))
	var low := _points[0]
	var high := _points[0]
	for q in _points:
		low = low.min(q)
		high = high.max(q)
	var extent := (high - low).max(Vector2.ONE)
	var fit := (size - Vector2(24.0, 24.0)) / extent
	var zoom := minf(fit.x, fit.y)
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, size * 0.5) * flip * Transform2D(0.0, -(low + high) * 0.5)
