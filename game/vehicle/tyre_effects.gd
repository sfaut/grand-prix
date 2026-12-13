class_name TyreEffects
extends Node3D
## Tyre smoke and squeal, driven by how fast each contact patch slides.
##
## Each wheel has a smoke emitter that follows its contact point and puffs
## while the patch slides faster than smoke_slip (wheelspin, lock or a
## sideways slide); the puffs stay in the world, so they trail behind. One
## squeal sound, synthesized from filtered noise, grows with the fastest
## sliding wheel.

## The car whose tyres these are (the parent by default).
@export var car: Car
## Look and sound of the effects (settings/tyre_effects.tres).
@export var settings: TyreEffectsSettings = preload("res://settings/tyre_effects.tres")

## Smoke emitter of each wheel, in the order of car.wheels.
var _smoke: Array[CPUParticles3D] = []
## Squeal sound and its generator playback.
var _squeal: AudioStreamPlayer3D
var _playback: AudioStreamGeneratorPlayback
## Squeal filter state (state-variable filter) and smoothed volume.
var _low := 0.0
var _band := 0.0
var _level := 0.0


func _ready() -> void:
	if car == null:
		car = get_parent() as Car
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = settings.mix_rate
	generator.buffer_length = settings.buffer_length
	_squeal = AudioStreamPlayer3D.new()
	_squeal.stream = generator
	_squeal.unit_size = settings.unit_size
	add_child(_squeal)
	_squeal.play()
	_playback = _squeal.get_stream_playback() as AudioStreamGeneratorPlayback


func _process(_delta: float) -> void:
	if car == null:
		return
	if _smoke.size() != car.wheels.size():
		_build_smoke()
	var fastest := 0.0
	for i in car.wheels.size():
		var w := car.wheels[i]
		var smoke := _smoke[i]
		smoke.emitting = w.contact and w.slip_speed > settings.smoke_slip
		if w.contact:
			smoke.global_position = w.contact_point
			fastest = maxf(fastest, w.slip_speed)
	var s := settings
	_push_squeal(clampf((fastest - s.squeal_start) / (s.squeal_full - s.squeal_start), 0.0, 1.0))


## Creates one smoke emitter per wheel: soft gray puffs that rise, grow and
## fade.
func _build_smoke() -> void:
	for smoke in _smoke:
		smoke.queue_free()
	_smoke.clear()
	var s := settings
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(0.5, 0.0)
	puff.gradient = Gradient.new()
	puff.gradient.set_color(0, Color(1, 1, 1, 1))
	puff.gradient.set_color(1, Color(1, 1, 1, 0))
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = puff
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad := QuadMesh.new()
	quad.material = material
	var fade := Gradient.new()
	fade.set_color(0, s.smoke_color)
	fade.set_color(1, Color(s.smoke_color, 0.0))
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, s.smoke_size_start))
	grow.add_point(Vector2(1.0, 1.0))
	for w in car.wheels:
		var smoke := CPUParticles3D.new()
		smoke.mesh = quad
		smoke.amount = s.smoke_amount
		smoke.lifetime = s.smoke_lifetime
		smoke.local_coords = false
		smoke.emitting = false
		smoke.direction = Vector3.UP
		smoke.spread = s.smoke_spread
		smoke.initial_velocity_min = s.smoke_speed_min
		smoke.initial_velocity_max = s.smoke_speed_max
		smoke.gravity = Vector3(0.0, s.smoke_rise, 0.0)
		smoke.damping_min = s.smoke_damping_min
		smoke.damping_max = s.smoke_damping_max
		smoke.scale_amount_min = s.smoke_size_min
		smoke.scale_amount_max = s.smoke_size_max
		smoke.scale_amount_curve = grow
		smoke.color_ramp = fade
		smoke.name = "Smoke_" + w.node.name.trim_prefix("Wheel_")
		add_child(smoke)
		_smoke.append(smoke)


## Generates the squeal for the frames the audio buffer can take, at the given
## intensity (0 to 1).
func _push_squeal(intensity: float) -> void:
	if _playback == null:
		return
	var s := settings
	var pitch := lerpf(s.squeal_pitch_low, s.squeal_pitch_high, intensity)
	var f := 2.0 * sin(PI * pitch / s.mix_rate)
	var q := 1.0 / s.squeal_resonance
	var level_step := 1.0 - exp(-s.level_response / s.mix_rate)
	for i in _playback.get_frames_available():
		_level += (intensity * s.squeal_level - _level) * level_step
		# State-variable band-pass filter on white noise.
		var noise := randf() * 2.0 - 1.0
		_low += f * _band
		var high := noise - _low - q * _band
		_band += f * high
		var sample := clampf(_band * q * s.squeal_gain, -1.0, 1.0) * _level
		_playback.push_frame(Vector2(sample, sample))
