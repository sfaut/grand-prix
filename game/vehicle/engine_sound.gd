class_name EngineSound
extends AudioStreamPlayer3D
## Engine sound, synthesized live from the car's rpm and throttle.
##
## A V10 fires five times per crankshaft turn, so its tone sits at
## rpm / 60 × 5 Hz (1 000 Hz at 12 000 rpm). The waveform is that firing
## frequency with a few harmonics, plus a half-order component for the
## roughness of the crank. Louder on throttle, quieter on overrun. When the
## driven wheels spin, the rpm climbs to the limiter, and so does the tone:
## the first sign of wheelspin.

## The car whose engine this is (the parent by default).
@export var car: Car
## Character of the engine sound (settings/sounds/v10.tres).
@export var settings: EngineSoundSettings = preload("res://settings/sounds/v10.tres")

## Generator playback the samples are pushed to.
var _playback: AudioStreamGeneratorPlayback
## Phase of the firing frequency, in turns (0 to 1).
var _phase := 0.0
## Phase of the half-order component, in turns.
var _half_phase := 0.0
## Smoothed rpm and volume.
var _rpm := 0.0
var _level := 0.0
## Sum of the amplitudes, to keep the samples within ±1.
var _norm := 1.0


func _ready() -> void:
	if car == null:
		car = get_parent() as Car
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = settings.mix_rate
	generator.buffer_length = settings.buffer_length
	stream = generator
	unit_size = settings.unit_size
	_norm = settings.half_order
	for a: float in settings.harmonics:
		_norm += a
	play()
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback


func _process(_delta: float) -> void:
	if _playback == null or car == null:
		return
	var s := settings
	var mix_rate := s.mix_rate
	var level_target := lerpf(s.idle_level, s.full_level, car.controls.throttle)
	if car.engine_torque < 0.0:
		level_target = s.idle_level * s.overrun_factor
	var rpm_step := 1.0 - exp(-s.rpm_response / mix_rate)
	var level_step := 1.0 - exp(-s.level_response / mix_rate)
	for i in _playback.get_frames_available():
		_rpm += (car.rpm - _rpm) * rpm_step
		_level += (level_target - _level) * level_step
		var frequency := _rpm / 60.0 * s.pulses_per_turn
		_phase = fmod(_phase + frequency / mix_rate, 1.0)
		_half_phase = fmod(_half_phase + 0.5 * frequency / mix_rate, 1.0)
		var x := TAU * _phase
		var sample := s.half_order * sin(TAU * _half_phase)
		for k in s.harmonics.size():
			sample += s.harmonics[k] * sin((k + 1) * x)
		sample *= _level / _norm
		_playback.push_frame(Vector2(sample, sample))
