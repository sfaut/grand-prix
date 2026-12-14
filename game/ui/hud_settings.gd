class_name HudSettings
extends Resource
## Settings of the overlays: race overlay (lap times, warning lights, dashboard,
## minimap) and telemetry.
##
## The values live in settings/hud.tres; settings/README.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Panels")
## Background of the overlay panels (red, green, blue, opacity).
@export var panel_color := Color(0, 0, 0, 0)
## Fonts of the overlay text, the first one installed wins.
@export var font_names := PackedStringArray()
## Space between a panel edge and its text, in px.
@export var panel_padding := 0
## Corner radius of the panels, in px.
@export var panel_corner := 0
## Color of the overlay text.
@export var text_color := Color(0, 0, 0, 0)
## Distance from the screen edges to the panels, in px.
@export var screen_margin := 0.0

@export_group("Lap times")
## Text size of the lap times, in px.
@export var lap_font_size := 0

@export_group("Warning lights")
## Text size of the warning lights, in px.
@export var light_font_size := 0
## Space between the warning lights, in px.
@export var light_spacing := 0
## Slip ratio beyond which a wheel counts as spinning (or, negative, locking),
## as a multiple of the tyre's peak slip ratio.
@export var light_slip_factor := 0.0
## Color of a warning light that is off.
@export var light_off := Color(0, 0, 0, 0)
## Color of the SPIN light when on.
@export var light_spin := Color(0, 0, 0, 0)
## Color of the LOCK light when on.
@export var light_lock := Color(0, 0, 0, 0)

@export_group("Minimap")
## Size of the minimap, in px (in rotating mode, the car is at the center and
## the track fits in a circle of the smaller side).
@export var minimap_size := Vector2.ZERO
## Mode at start: rotating (centered on the car, heading up) instead of fixed
## (north up).
@export var minimap_rotating := false
## Margin around the whole track, in px.
@export var minimap_fit_margin := 0.0
## Road height above which a stretch is drawn as raised (over the road beneath),
## in m.
@export var minimap_raised_height := 0.0
## Distance between the points of the drawn road, in m.
@export var minimap_point_step := 0.0
## Width of the drawn road, in px.
@export var minimap_road_width := 0.0
## Width of the outline on each side of the road, in px: it keeps the road
## readable over any background, and sets the raised stretches off the road
## beneath.
@export var minimap_outline_width := 0.0
## Color of the road.
@export var minimap_road_color := Color(0, 0, 0, 0)
## Color of the road outline.
@export var minimap_outline_color := Color(0, 0, 0, 0)
## Color of the car marker and of the start line.
@export var minimap_car_color := Color(0, 0, 0, 0)
## Length of the car marker, in px.
@export var minimap_car_length := 0.0
## Width of the car marker, in px.
@export var minimap_car_width := 0.0
## Length of the start line tick, in px.
@export var minimap_start_length := 0.0
## Width of the start line tick, in px.
@export var minimap_start_width := 0.0

@export_group("Dashboard")
## Radius of the rev counter dial, in px.
@export var dash_radius := 0.0
## Needle angle at 0 rpm and at dash_max_rpm, in degrees clockwise from
## straight up.
@export var dash_min_angle := 0.0
@export var dash_max_angle := 0.0
## Top of the rev counter scale, in rpm.
@export var dash_max_rpm := 0.0
## Numbered graduation step, in rpm (the numbers are in thousands of rpm).
@export var dash_major_step := 0.0
## Intervals between two numbered graduations (2: one small tick in between).
@export var dash_minor_divisions := 0
## Color of the dial face.
@export var dash_face_color := Color(0, 0, 0, 0)
## Color of the dial rim, graduations and numbers.
@export var dash_scale_color := Color(0, 0, 0, 0)
## Width of the dial rim, in px.
@export var dash_rim_width := 0.0
## Length and width of the numbered graduations, in px.
@export var dash_major_tick_length := 0.0
@export var dash_major_tick_width := 0.0
## Length and width of the small graduations, in px.
@export var dash_minor_tick_length := 0.0
@export var dash_minor_tick_width := 0.0
## Width of the colored bands along the rim, in px.
@export var dash_band_width := 0.0
## Color of the under-revving band, from 0 to the car's downshift_rpm.
@export var dash_underrev_color := Color(0, 0, 0, 0)
## Color of the shift-soon band, from dash_shift_warning below the car's
## upshift_rpm to its rev limiter.
@export var dash_shift_color := Color(0, 0, 0, 0)
## How far below the car's upshift_rpm the shift-soon band starts, in rpm.
@export var dash_shift_warning := 0.0
## Color of the band from the car's rev limiter (redline_rpm) to the top of
## the scale.
@export var dash_redline_color := Color(0, 0, 0, 0)
## Distance from the rim to the center of the numbers, in px.
@export var dash_label_inset := 0.0
## Text size of the numbers and of the "×1000 rpm" caption, in px.
@export var dash_label_font_size := 0
## Height of the caption above the center, as a share of the radius.
@export var dash_caption_offset := 0.0
## Color and width of the needle, in px.
@export var dash_needle_color := Color(0, 0, 0, 0)
@export var dash_needle_width := 0.0
## Fastest swing of the needle, in rpm per second: it moves at most this fast
## towards the engine speed, so a gear change sweeps it instead of making it
## jump.
@export var dash_needle_rate := 0.0
## Where the needle starts and ends, as shares of the radius from the center
## (it leaves the center free for the gear).
@export var dash_needle_inner := 0.0
@export var dash_needle_outer := 0.0
## Text size of the gear, in px.
@export var dash_gear_font_size := 0
## Text size of the speed and of its unit, in px.
@export var dash_speed_font_size := 0
@export var dash_unit_font_size := 0
## Height of the gearbox mode (AUTO or MANUAL) below the center, as a share of
## the radius.
@export var dash_mode_offset := 0.0
## Height of the speed below the center, as a share of the radius.
@export var dash_speed_offset := 0.0
## Distance from the speed down to its unit, in px.
@export var dash_unit_gap := 0.0
## Weight of the gear and speed text (400 regular, 700 bold).
@export var dash_font_weight := 0

@export_group("Telemetry")
## Text size of the telemetry, in px.
@export var telemetry_font_size := 0
## Refresh rate of the telemetry text, in updates per second.
@export var telemetry_refresh_rate := 0.0


## Builds the style box of an overlay panel.
func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = panel_color
	style.set_content_margin_all(panel_padding)
	style.set_corner_radius_all(panel_corner)
	return style


## Builds the font of the overlay text, of the given weight (400 regular, 700 bold).
func font(weight := 400) -> SystemFont:
	var system_font := SystemFont.new()
	system_font.font_names = font_names
	system_font.font_weight = weight
	return system_font
