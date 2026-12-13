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

## Sample rate of the generated sound, in Hz.
const MIX_RATE := 22050.0
## Firing pulses per crankshaft turn (half the cylinders of a four-stroke).
const PULSES_PER_TURN := 5.0
## Amplitudes of the firing frequency and its harmonics (1×, 2×, 3×, 4×).
const HARMONICS := [1.0, 0.6, 0.35, 0.2]
## Amplitude of the half-order component.
const HALF_ORDER := 0.25
## Volume with the throttle closed and fully open (0 to 1).
const IDLE_LEVEL := 0.18
const FULL_LEVEL := 0.45
## How fast the tone follows the rpm and the volume the throttle, in 1/s.
const RPM_RESPONSE := 30.0
const LEVEL_RESPONSE := 12.0

## The car whose engine this is (the parent by default).
@export var car: Car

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
	generator.mix_rate = MIX_RATE
	generator.buffer_length = 0.1
	stream = generator
	unit_size = 8.0
	_norm = HALF_ORDER
	for a: float in HARMONICS:
		_norm += a
	play()
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback


func _process(_delta: float) -> void:
	if _playback == null or car == null:
		return
	var level_target := lerpf(IDLE_LEVEL, FULL_LEVEL, car.controls.throttle)
	if car.engine_torque < 0.0:
		level_target = IDLE_LEVEL * 0.8
	var rpm_step := 1.0 - exp(-RPM_RESPONSE / MIX_RATE)
	var level_step := 1.0 - exp(-LEVEL_RESPONSE / MIX_RATE)
	for i in _playback.get_frames_available():
		_rpm += (car.rpm - _rpm) * rpm_step
		_level += (level_target - _level) * level_step
		var frequency := _rpm / 60.0 * PULSES_PER_TURN
		_phase = fmod(_phase + frequency / MIX_RATE, 1.0)
		_half_phase = fmod(_half_phase + 0.5 * frequency / MIX_RATE, 1.0)
		var x := TAU * _phase
		var sample := HALF_ORDER * sin(TAU * _half_phase)
		for k in HARMONICS.size():
			sample += HARMONICS[k] * sin((k + 1) * x)
		sample *= _level / _norm
		_playback.push_frame(Vector2(sample, sample))
