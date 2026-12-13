class_name TyreEffects
extends Node3D
## Tyre smoke and squeal, driven by how fast each contact patch slides.
##
## Each wheel has a smoke emitter that follows its contact point and puffs
## while the patch slides faster than SMOKE_SLIP (wheelspin, lock or a
## sideways slide); the puffs stay in the world, so they trail behind. One
## squeal sound, synthesized from filtered noise, grows with the fastest
## sliding wheel.

## Sliding speed above which a tyre smokes, in m/s.
const SMOKE_SLIP := 3.0
## Sliding speed at which the squeal starts and reaches full volume, in m/s.
const SQUEAL_START := 1.5
const SQUEAL_FULL := 10.0
## Squeal volume at full slide (0 to 1).
const SQUEAL_LEVEL := 0.35
## Squeal pitch at the start of a slide and at full slide, in Hz.
const SQUEAL_PITCH_LOW := 700.0
const SQUEAL_PITCH_HIGH := 1100.0
## Sharpness of the squeal filter (higher is more tonal).
const SQUEAL_RESONANCE := 12.0
## Sample rate of the squeal, in Hz.
const MIX_RATE := 22050.0
## How fast the squeal volume follows the slide, in 1/s.
const LEVEL_RESPONSE := 15.0

## The car whose tyres these are (the parent by default).
@export var car: Car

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
	generator.mix_rate = MIX_RATE
	generator.buffer_length = 0.1
	_squeal = AudioStreamPlayer3D.new()
	_squeal.stream = generator
	_squeal.unit_size = 8.0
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
		smoke.emitting = w.contact and w.slip_speed > SMOKE_SLIP
		if w.contact:
			smoke.global_position = w.contact_point
			fastest = maxf(fastest, w.slip_speed)
	_push_squeal(clampf((fastest - SQUEAL_START) / (SQUEAL_FULL - SQUEAL_START), 0.0, 1.0))


## Creates one smoke emitter per wheel: soft gray puffs that rise, grow and
## fade.
func _build_smoke() -> void:
	for smoke in _smoke:
		smoke.queue_free()
	_smoke.clear()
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
	fade.set_color(0, Color(0.85, 0.86, 0.87, 0.55))
	fade.set_color(1, Color(0.85, 0.86, 0.87, 0.0))
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.0))
	for w in car.wheels:
		var smoke := CPUParticles3D.new()
		smoke.mesh = quad
		smoke.amount = 48
		smoke.lifetime = 1.6
		smoke.local_coords = false
		smoke.emitting = false
		smoke.direction = Vector3.UP
		smoke.spread = 45.0
		smoke.initial_velocity_min = 0.3
		smoke.initial_velocity_max = 1.2
		smoke.gravity = Vector3(0.0, 0.5, 0.0)
		smoke.damping_min = 0.5
		smoke.damping_max = 1.0
		smoke.scale_amount_min = 0.8
		smoke.scale_amount_max = 1.4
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
	var pitch := lerpf(SQUEAL_PITCH_LOW, SQUEAL_PITCH_HIGH, intensity)
	var f := 2.0 * sin(PI * pitch / MIX_RATE)
	var q := 1.0 / SQUEAL_RESONANCE
	var level_step := 1.0 - exp(-LEVEL_RESPONSE / MIX_RATE)
	for i in _playback.get_frames_available():
		_level += (intensity * SQUEAL_LEVEL - _level) * level_step
		# State-variable band-pass filter on white noise.
		var noise := randf() * 2.0 - 1.0
		_low += f * _band
		var high := noise - _low - q * _band
		_band += f * high
		var sample := clampf(_band * q * 4.0, -1.0, 1.0) * _level
		_playback.push_frame(Vector2(sample, sample))
