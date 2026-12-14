class_name Dashboard
extends Control
## Rev counter with the gear and the speed, drawn from the car's state.
##
## A round dial: the needle shows the engine speed on a scale in thousands
## of rpm, with colored bands from the car's setup: blue below its downshift
## point (under-revving), yellow from shortly before its upshift point (shift
## soon) and red from its rev limiter; the gear sits in the
## middle (R in reverse), the gearbox mode (AUTO or MANUAL) under it, and the
## speed in km/h in the gap at the bottom of the scale. The node's size is the dial's bounding square.

## The car to show.
@export var car: Car
## Look of the dial (settings/hud.tres).
@export var settings: HudSettings = preload("res://settings/hud.tres")

## Font of the numbers and the unit, and the heavier one of the gear and speed.
var _font: Font
var _bold: Font
## Engine speed the needle shows, in rpm: it moves towards the car's at
## dash_needle_rate, as a real needle swings instead of jumping on a shift.
var _needle_rpm := 0.0


func _ready() -> void:
	_font = settings.font()
	_bold = settings.font(settings.dash_font_weight)
	custom_minimum_size = Vector2.ONE * 2.0 * settings.dash_radius


func _process(delta: float) -> void:
	if car:
		_needle_rpm = move_toward(_needle_rpm, clampf(car.rpm, 0.0, settings.dash_max_rpm),
				settings.dash_needle_rate * delta)
	queue_redraw()


func _draw() -> void:
	var s := settings
	var radius := s.dash_radius
	var center := size * 0.5
	draw_circle(center, radius, s.dash_face_color)
	draw_arc(center, radius - s.dash_rim_width * 0.5, 0.0, TAU, 96, s.dash_scale_color, s.dash_rim_width, true)
	if car:
		var redline := minf(car.setup.redline_rpm, s.dash_max_rpm)
		var shift := minf(car.setup.upshift_rpm - s.dash_shift_warning, redline)
		_draw_band(center, 0.0, car.setup.downshift_rpm, s.dash_underrev_color)
		_draw_band(center, shift, redline, s.dash_shift_color)
		_draw_band(center, redline, s.dash_max_rpm, s.dash_redline_color)
	# Graduations, numbered in thousands of rpm.
	var minor_step := s.dash_major_step / maxi(s.dash_minor_divisions, 1)
	var count := roundi(s.dash_max_rpm / minor_step)
	var inner := radius - s.dash_rim_width
	for i in count + 1:
		var rpm := i * minor_step
		var direction := _direction(rpm)
		var major := i % maxi(s.dash_minor_divisions, 1) == 0
		var length := s.dash_major_tick_length if major else s.dash_minor_tick_length
		var width := s.dash_major_tick_width if major else s.dash_minor_tick_width
		draw_line(center + direction * inner, center + direction * (inner - length), s.dash_scale_color, width, true)
		if major:
			_draw_centered(_font, center + direction * (radius - s.dash_label_inset),
					str(roundi(rpm / 1000.0)), s.dash_label_font_size, s.dash_scale_color)
	_draw_centered(_font, center + Vector2(0.0, -s.dash_caption_offset * radius), "×1000 rpm",
			s.dash_label_font_size, s.dash_scale_color)
	if car == null:
		return
	# Needle.
	var needle := _direction(_needle_rpm)
	draw_line(center + needle * radius * s.dash_needle_inner, center + needle * radius * s.dash_needle_outer,
			s.dash_needle_color, s.dash_needle_width, true)
	# Gear, then the speed and its unit.
	var gear := "R" if car.gear < 0 else str(car.gear)
	_draw_centered(_bold, center, gear, s.dash_gear_font_size, s.text_color)
	_draw_centered(_font, center + Vector2(0.0, s.dash_mode_offset * radius),
			"AUTO" if car.controls.automatic else "MANUAL", s.dash_label_font_size, s.dash_scale_color)
	var speed_y := center.y + s.dash_speed_offset * radius
	_draw_centered(_bold, Vector2(center.x, speed_y), str(roundi(absf(car.speed) * 3.6)),
			s.dash_speed_font_size, s.text_color)
	_draw_centered(_font, Vector2(center.x, speed_y + s.dash_unit_gap), "km/h",
			s.dash_unit_font_size, s.text_color)


## Draws a colored band along the inside of the rim, from [param from] to
## [param to] rpm.
func _draw_band(center: Vector2, from: float, to: float, color: Color) -> void:
	var s := settings
	if to <= from:
		return
	var band := s.dash_radius - s.dash_rim_width - s.dash_band_width * 0.5
	draw_arc(center, band, _arc_angle(from), _arc_angle(to), 32, color, s.dash_band_width, true)


## Needle angle for [param rpm] in Godot's drawing convention (radians, 0
## pointing right, growing clockwise on screen).
func _arc_angle(rpm: float) -> float:
	var s := settings
	var degrees := lerpf(s.dash_min_angle, s.dash_max_angle, rpm / s.dash_max_rpm)
	return deg_to_rad(degrees) - PI * 0.5


## Unit vector from the center towards [param rpm] on the scale.
func _direction(rpm: float) -> Vector2:
	return Vector2.from_angle(_arc_angle(rpm))


## Draws [param text] centered on [param where] (horizontally, and vertically
## on its capital letters).
func _draw_centered(font: Font, where: Vector2, text: String, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	# Capital letters and digits are about 70 % of the ascent.
	var cap := font.get_ascent(font_size) * 0.7
	draw_string(font, where + Vector2(-width * 0.5, cap * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
