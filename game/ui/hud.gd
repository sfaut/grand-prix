class_name Hud
extends CanvasLayer
## Race overlay: lap times in the top right corner, the dashboard (rev
## counter, gear, speed) in the bottom left one, the minimap in the bottom
## right one, and two warning lights at the top center: SPIN while a driven
## wheel spins, LOCK while a wheel locks.

## The car the overlay follows.
@export var car: Car
## The track it drives on.
@export var track: FigureEightTrack
## The car's lap timer.
@export var lap_timer: LapTimer

## Look of the overlay (settings/hud.tres).
@export var settings: HudSettings = preload("res://settings/hud.tres")

## Lap times readout.
var _label: Label
## The minimap.
var _minimap: Minimap
## Warning lights.
var _spin_light: Label
var _lock_light: Label


func _ready() -> void:
	var margin := settings.screen_margin
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.position = Vector2(-margin, margin)
	var style := settings.panel_style()
	panel.add_theme_stylebox_override(&"panel", style)
	_label = Label.new()
	var font := settings.font()
	_label.add_theme_font_override(&"font", font)
	_label.add_theme_font_size_override(&"font_size", settings.lap_font_size)
	_label.add_theme_color_override(&"font_color", settings.text_color)
	panel.add_child(_label)
	add_child(panel)

	_minimap = Minimap.new()
	_minimap.track = track
	_minimap.car = car
	_minimap.settings = settings
	_minimap.rotating = settings.minimap_rotating
	_minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_minimap.offset_left = -settings.minimap_size.x - margin
	_minimap.offset_top = -settings.minimap_size.y - margin
	_minimap.offset_right = -margin
	_minimap.offset_bottom = -margin
	add_child(_minimap)

	var dashboard := Dashboard.new()
	dashboard.car = car
	dashboard.settings = settings
	var diameter := 2.0 * settings.dash_radius
	dashboard.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dashboard.offset_left = margin
	dashboard.offset_top = -diameter - margin
	dashboard.offset_right = margin + diameter
	dashboard.offset_bottom = -margin
	add_child(dashboard)

	var lights := PanelContainer.new()
	lights.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lights.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lights.position.y = margin
	lights.add_theme_stylebox_override(&"panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", settings.light_spacing)
	_spin_light = _light("SPIN", font)
	_lock_light = _light("LOCK", font)
	row.add_child(_spin_light)
	row.add_child(_lock_light)
	lights.add_child(row)
	add_child(lights)


func _process(_delta: float) -> void:
	_update_lights()
	if lap_timer == null:
		return
	var t := lap_timer
	var current := LapTimer.format(t.current) if t.running else "-:--.--"
	if t.running and not t.valid:
		current += " (void)"
	_label.text = "LAP  %d\nTIME %s\nLAST %s\nBEST %s" % [
		t.laps + 1, current, LapTimer.format(t.last), LapTimer.format(t.best)]


## Lights the warning lights from the wheels' slip ratios.
func _update_lights() -> void:
	if car == null:
		return
	var limit := settings.light_slip_factor * car.setup.peak_slip_ratio
	var spinning := false
	var locking := false
	for w in car.wheels:
		if not w.contact:
			continue
		spinning = spinning or (w.driven and w.slip_ratio > limit)
		locking = locking or w.slip_ratio < -limit
	_spin_light.add_theme_color_override(&"font_color", settings.light_spin if spinning else settings.light_off)
	_lock_light.add_theme_color_override(&"font_color", settings.light_lock if locking else settings.light_off)


## Creates a warning light: a bold label, off.
func _light(text: String, font: Font) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", settings.light_font_size)
	label.add_theme_color_override(&"font_color", settings.light_off)
	return label
