class_name HudSettings
extends Resource
## Settings of the overlays: race overlay (lap times, warning lights, minimap) and
## telemetry.
##
## The values live in settings/hud.tres; docs/implementation.md documents each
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
## Size of the minimap, in px.
@export var minimap_size := Vector2.ZERO
## Mode at start: rotating (centered on the car, heading up) instead of fixed.
@export var minimap_rotating := false
## Distance from the car to the edge of the minimap in rotating mode, in m.
@export var minimap_range := 0.0
## Margin around the whole track in fixed mode, in px.
@export var minimap_fit_margin := 0.0
## Road height above which a stretch is drawn as raised (over the road beneath),
## in m.
@export var minimap_raised_height := 0.0
## Distance between the points of the drawn road, in m.
@export var minimap_point_step := 0.0
## Width of the drawn road, in px.
@export var minimap_road_width := 0.0
## Width of the outline on each side of a raised stretch, in px.
@export var minimap_outline_width := 0.0
## Color of the road.
@export var minimap_road_color := Color(0, 0, 0, 0)
## Outline of the raised road.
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


## Builds the font of the overlay text.
func font() -> SystemFont:
	var system_font := SystemFont.new()
	system_font.font_names = font_names
	return system_font
