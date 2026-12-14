class_name Minimap
extends Control
## Map of the track seen from above, with the car on it.
##
## Drawn without a background, over the scene. Two modes, switched with the
## "toggle_minimap" action (M, or the gamepad's D-pad up): rotating, the whole
## track turned so that the car's heading points up, around the track's
## center, at a scale that fits it in any direction; fixed, the whole track
## north-up. Neither mode cuts the track. On the map, the car's left is the screen's left: screen x
## is −world x and screen y is −world z. The road has a dark outline that
## keeps it readable over the sky or the grass; the raised part is drawn
## last, with its outline, so the bridge reads as passing over.

## The track to draw.
@export var track: FigureEightTrack
## The car to show.
@export var car: Car
## Look of the map (settings/hud.tres).
@export var settings: HudSettings = preload("res://settings/hud.tres")
## Rotating mode (the car's heading up) instead of fixed.
@export var rotating := false

## Road points (x, z) and their heights, every minimap_point_step meters.
var _points := PackedVector2Array()
var _heights := PackedFloat32Array()
## Center of the track's bounding box (x, z), and the distance from it to the
## farthest road point, in m.
var _center := Vector2.ZERO
var _reach := 1.0
## Size of the track's bounding box (x, z), in m.
var _extent := Vector2.ONE


func _ready() -> void:
	if track:
		var count := int(track.length / settings.minimap_point_step)
		for i in count + 1:
			var p := track.point_at(i * track.length / count)
			_points.append(Vector2(p.x, p.z))
			_heights.append(p.y)
		var low := _points[0]
		var high := _points[0]
		for q in _points:
			low = low.min(q)
			high = high.max(q)
		_center = (low + high) * 0.5
		_extent = (high - low).max(Vector2.ONE)
		for q in _points:
			_reach = maxf(_reach, q.distance_to(_center))


func _process(_delta: float) -> void:
	if InputMap.has_action(&"toggle_minimap") and Input.is_action_just_pressed(&"toggle_minimap"):
		rotating = not rotating
	queue_redraw()


func _draw() -> void:
	var s := settings
	if _points.is_empty():
		return
	var to_map := _world_to_map()
	var outline := s.minimap_road_width + 2.0 * s.minimap_outline_width
	# Ground-level road, then the raised stretches over it; each pass draws
	# the outlines first, then the road over them.
	for raised in [false, true]:
		var segments := PackedVector2Array()
		for i in _points.size() - 1:
			var high := minf(_heights[i], _heights[i + 1]) > s.minimap_raised_height
			if high != raised:
				continue
			var a := to_map * _points[i]
			var b := to_map * _points[i + 1]
			segments.append(a)
			segments.append(b)
		if segments.is_empty():
			continue
		for k in range(0, segments.size(), 2):
			draw_line(segments[k], segments[k + 1], s.minimap_outline_color, outline)
		for k in range(0, segments.size(), 2):
			draw_line(segments[k], segments[k + 1], s.minimap_road_color, s.minimap_road_width)
	# Start line: a tick across the road.
	var start := to_map * _points[0]
	var along := (to_map * _points[1] - start).normalized()
	var across := Vector2(-along.y, along.x) * s.minimap_start_length * 0.5
	draw_line(start - across, start + across, s.minimap_car_color, s.minimap_start_width)
	if car:
		var p := car.global_position
		var f := car.global_transform.basis.z
		var center := to_map * Vector2(p.x, p.z)
		var heading := (to_map.basis_xform(Vector2(f.x, f.z))).normalized()
		var side := Vector2(-heading.y, heading.x) * s.minimap_car_width * 0.5
		# A triangle pointing ahead, with the car's position at its centroid.
		var tip := heading * s.minimap_car_length * 2.0 / 3.0
		var back := -heading * s.minimap_car_length / 3.0
		draw_colored_polygon(PackedVector2Array([
			center + tip, center + back + side, center + back - side,
		]), s.minimap_car_color)


## Transform from world (x, z) to map pixels for the current mode.
func _world_to_map() -> Transform2D:
	# World (x, z) to screen axes: x mirrored, z pointing down the screen.
	var flip := Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2.ZERO)
	var margin := settings.minimap_fit_margin
	if rotating and car:
		var f := car.global_transform.basis.z
		# Rotate so the car's heading (flipped) points up the screen; the
		# circle holding every road point fits whatever the rotation.
		var heading := flip.basis_xform(Vector2(f.x, f.z))
		var angle := Vector2.UP.angle() - heading.angle()
		var zoom := (minf(size.x, size.y) * 0.5 - margin) / _reach
		return Transform2D(angle, Vector2(zoom, zoom), 0.0, size * 0.5) * flip * Transform2D(0.0, -_center)
	var fit := (size - 2.0 * Vector2(margin, margin)) / _extent
	var zoom := minf(fit.x, fit.y)
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, size * 0.5) * flip * Transform2D(0.0, -_center)
