class_name Hud
extends CanvasLayer
## Race overlay: lap times in the top right corner, the minimap in the bottom
## right one, and two warning lights at the top center: SPIN while a driven
## wheel spins, LOCK while a wheel locks.

## The car the overlay follows.
@export var car: Car
## The track it drives on.
@export var track: FigureEightTrack
## The car's lap timer.
@export var lap_timer: LapTimer

## Size of the minimap, in px.
const MINIMAP_SIZE := Vector2(300, 260)
## Margin from the screen edges, in px.
const MARGIN := 12.0
## Slip ratio beyond which a wheel counts as spinning (or, negative, locking):
## one and a half times the tyre's peak slip ratio.
const LIGHT_SLIP_FACTOR := 1.5
## Colors of a warning light: off, and on for SPIN and for LOCK.
const LIGHT_OFF := Color(0.35, 0.37, 0.4)
const LIGHT_SPIN := Color(1.0, 0.62, 0.1)
const LIGHT_LOCK := Color(1.0, 0.25, 0.2)

## Lap times readout.
var _label: Label
## The minimap.
var _minimap: Minimap
## Warning lights.
var _spin_light: Label
var _lock_light: Label


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.position = Vector2(-MARGIN, MARGIN)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.07, 0.78)
	style.set_content_margin_all(10)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override(&"panel", style)
	_label = Label.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Consolas", "Menlo", "monospace"])
	_label.add_theme_font_override(&"font", font)
	_label.add_theme_font_size_override(&"font_size", 18)
	_label.add_theme_color_override(&"font_color", Color(0.9, 0.93, 0.95))
	panel.add_child(_label)
	add_child(panel)

	_minimap = Minimap.new()
	_minimap.track = track
	_minimap.car = car
	_minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_minimap.offset_left = -MINIMAP_SIZE.x - MARGIN
	_minimap.offset_top = -MINIMAP_SIZE.y - MARGIN
	_minimap.offset_right = -MARGIN
	_minimap.offset_bottom = -MARGIN
	add_child(_minimap)

	var lights := PanelContainer.new()
	lights.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lights.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lights.position.y = MARGIN
	lights.add_theme_stylebox_override(&"panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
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
	var limit := LIGHT_SLIP_FACTOR * car.setup.peak_slip_ratio
	var spinning := false
	var locking := false
	for w in car.wheels:
		if not w.contact:
			continue
		spinning = spinning or (w.driven and w.slip_ratio > limit)
		locking = locking or w.slip_ratio < -limit
	_spin_light.add_theme_color_override(&"font_color", LIGHT_SPIN if spinning else LIGHT_OFF)
	_lock_light.add_theme_color_override(&"font_color", LIGHT_LOCK if locking else LIGHT_OFF)


## Creates a warning light: a bold label, off.
func _light(text: String, font: Font) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", 20)
	label.add_theme_color_override(&"font_color", LIGHT_OFF)
	return label
