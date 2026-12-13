class_name Hud
extends CanvasLayer
## Race overlay: lap times in the top right corner, the minimap in the bottom
## right one.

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

## Lap times readout.
var _label: Label
## The minimap.
var _minimap: Minimap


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


func _process(_delta: float) -> void:
	if lap_timer == null:
		return
	var t := lap_timer
	var current := LapTimer.format(t.current) if t.running else "-:--.--"
	if t.running and not t.valid:
		current += " (void)"
	_label.text = "LAP  %d\nTIME %s\nLAST %s\nBEST %s" % [
		t.laps + 1, current, LapTimer.format(t.last), LapTimer.format(t.best)]
