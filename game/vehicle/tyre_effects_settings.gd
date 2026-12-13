class_name TyreEffectsSettings
extends Resource
## Settings of the tyre smoke and squeal.
##
## The values live in settings/tyre_effects.tres; docs/implementation.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Smoke")
## Sliding speed of a contact patch above which its tyre smokes, in m/s.
@export var smoke_slip := 0.0
## Number of puffs alive at once per wheel, in puffs.
@export var smoke_amount := 0
## Lifetime of a puff, in s.
@export var smoke_lifetime := 0.0
## Spread of the puffs around the vertical, in degrees.
@export var smoke_spread := 0.0
## Slowest initial speed of a puff, in m/s.
@export var smoke_speed_min := 0.0
## Fastest initial speed of a puff, in m/s.
@export var smoke_speed_max := 0.0
## Upward acceleration of the puffs, in m/s².
@export var smoke_rise := 0.0
## Lowest slowdown of a puff, in m/s².
@export var smoke_damping_min := 0.0
## Highest slowdown of a puff, in m/s².
@export var smoke_damping_max := 0.0
## Smallest size of a puff at the end of its life, in m.
@export var smoke_size_min := 0.0
## Largest size of a puff at the end of its life, in m.
@export var smoke_size_max := 0.0
## Size of a puff when it appears, as a share of its final size.
@export var smoke_size_start := 0.0
## Color of a new puff (it fades to transparent).
@export var smoke_color := Color(0, 0, 0, 0)

@export_group("Squeal")
## Sliding speed at which the squeal starts, in m/s.
@export var squeal_start := 0.0
## Sliding speed at which the squeal reaches full volume, in m/s.
@export var squeal_full := 0.0
## Squeal volume at full slide (0 to 1).
@export var squeal_level := 0.0
## Squeal pitch at the start of a slide, in Hz.
@export var squeal_pitch_low := 0.0
## Squeal pitch at full slide, in Hz.
@export var squeal_pitch_high := 0.0
## Sharpness of the squeal filter (higher is more tonal).
@export var squeal_resonance := 0.0
## Gain applied after the filter.
@export var squeal_gain := 0.0
## How fast the squeal volume follows the slide, in 1/s.
@export var level_response := 0.0
## Distance at which the squeal is heard at full volume, in m.
@export var unit_size := 0.0
## Sample rate of the squeal, in Hz.
@export var mix_rate := 0.0
## Length of the audio buffer, in s.
@export var buffer_length := 0.0
