class_name Telemetry
extends CanvasLayer
## Debug telemetry overlay: car state and per-wheel physics, toggled with the
## "toggle_telemetry" action (F3, T, or the gamepad's Back button).

## The car to inspect.
@export var car: Car
## Refresh rate of the text, in updates per second.
@export var refresh_rate := 10.0

## Text block holding the readout.
var _label: Label
## Time since the last refresh, in s.
var _elapsed := 0.0


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.07, 0.78)
	style.set_content_margin_all(10)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override(&"panel", style)
	_label = Label.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Consolas", "Menlo", "monospace"])
	_label.add_theme_font_override(&"font", font)
	_label.add_theme_font_size_override(&"font_size", 13)
	_label.add_theme_color_override(&"font_color", Color(0.9, 0.93, 0.95))
	panel.add_child(_label)
	add_child(panel)


func _process(delta: float) -> void:
	if InputMap.has_action(&"toggle_telemetry") and Input.is_action_just_pressed(&"toggle_telemetry"):
		visible = not visible
	_elapsed += delta
	if not visible or car == null or _elapsed < 1.0 / refresh_rate:
		return
	_elapsed = 0.0
	_label.text = describe(car)


## Builds the readout for [param c].
static func describe(c: Car) -> String:
	var gear := "R" if c.gear < 0 else str(c.gear)
	var lines := PackedStringArray()
	lines.append("%6.1f km/h   gear %s   %5.0f rpm   engine %4.0f N·m" % [c.speed * 3.6, gear, c.rpm, c.engine_torque])
	lines.append("throttle %3.0f%%   brake %3.0f%%   steer %+4.0f%%   downforce %5.0f N" % [
		c.controls.throttle * 100.0, c.controls.brake * 100.0, c.controls.steer * 100.0, c.downforce])
	lines.append("")
	lines.append("wheel    load N   travel mm   spin rad/s   slip %   angle °    Fx N     Fy N")
	for w in c.wheels:
		lines.append("%-7s %7.0f   %8.1f   %10.1f   %6.1f   %6.1f  %7.0f  %7.0f" % [
			"%s_%s" % [w.axle, "L" if w.side > 0.0 else "R"],
			w.load,
			(w.compression - w.static_compression) * 1000.0,
			w.spin,
			w.slip_ratio * 100.0,
			rad_to_deg(w.slip_angle),
			w.tyre_force.x,
			w.tyre_force.y,
		])
	return "\n".join(lines)
