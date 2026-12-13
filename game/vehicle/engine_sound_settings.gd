class_name EngineSoundSettings
extends Resource
## Settings of a synthesized engine sound: one file per engine type.
##
## The values live in settings/sounds/v10.tres; docs/implementation.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Tone")
## Firing pulses per crankshaft turn: half the cylinders of a four-stroke (5 for
## a V10).
@export var pulses_per_turn := 0.0
## Amplitudes of the firing frequency and its harmonics (1×, 2×, 3×…).
@export var harmonics := PackedFloat32Array()
## Amplitude of the half-order component: the roughness of the crank.
@export var half_order := 0.0

@export_group("Volume")
## Volume with the throttle closed (0 to 1).
@export var idle_level := 0.0
## Volume with the throttle fully open (0 to 1).
@export var full_level := 0.0
## Volume on overrun (engine braking), as a share of idle_level.
@export var overrun_factor := 0.0
## Distance at which the sound is heard at full volume, in m.
@export var unit_size := 0.0

@export_group("Response")
## How fast the tone follows the rpm, in 1/s.
@export var rpm_response := 0.0
## How fast the volume follows the throttle, in 1/s.
@export var level_response := 0.0

@export_group("Synthesis")
## Sample rate of the generated sound, in Hz.
@export var mix_rate := 0.0
## Length of the audio buffer: shorter reacts faster, longer is safer against
## gaps, in s.
@export var buffer_length := 0.0
