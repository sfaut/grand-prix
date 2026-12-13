# Implementation notes

How the game is built, system by system: what each part computes, the conventions it relies on, the parameters that tune it and how to check a change. Keep this file in step with the code: a change to a system updates its section.

Deferred features are listed in [backlog.md](backlog.md).

## Where the tuning values live

Values meant to be tuned are kept in data files, one per subject; this document explains each of them. The scripts that declare them only document their meaning and give neutral defaults (0): Godot's editor leaves out of a .tres every value equal to its script default when it saves the file, so the file must differ from the defaults to keep every value. The editor also drops comments from a .tres, which is why the explanations live here.

| File | Content | Documented in |
| --- | --- | --- |
| `settings/cars/<car>.tres` (`CarSetup`) | One per car, for the teams: mass, suspension, tyres, engine, gearbox, brakes, aero | [Tuning values](#tuning-values) |
| `settings/physics.tres` (`PhysicsSettings`) | Shared by every car: suspension limits, gearbox automation, numerics | [General physics settings](#general-physics-settings) |
| `settings/sounds/v10.tres` (`EngineSoundSettings`) | Character of an engine sound, one file per engine type | [Engine sound settings](#engine-sound-settings) |
| `settings/tyre_effects.tres` (`TyreEffectsSettings`) | Tyre smoke and squeal | [Tyre effects settings](#tyre-effects-settings) |
| `settings/player_driver.tres` (`PlayerDriverSettings`) | Keyboard and gamepad steering | [Player driver settings](#player-driver-settings) |
| `settings/ai_driver.tres` (`TrackDriverSettings`) | Skill of the computer driver; a weaker driver deviates from these values | [Computer driver settings](#computer-driver-settings) |
| `settings/camera.tres` (`CameraSettings`) | Chase and cockpit views, field of view | [Camera settings](#camera-settings) |
| `settings/hud.tres` (`HudSettings`) | Race overlay, minimap and telemetry: colors, sizes, fonts | [Overlay settings](#overlay-settings) |
| `settings/race.tres` (`RaceSettings`) | Start position and lap counting | [Race settings](#race-settings) |
| `settings/tracks/figure_eight.tres` (`FigureEightSettings`) | Shape and look of the figure-eight circuit | [Circuit settings](#circuit-settings) |
| `settings/showroom.tres` (`ShowroomSettings`) | Showroom camera orbit | [Showroom settings](#showroom-settings) |
| `settings/autotest.tres` (`AutotestSettings`) | Autotest phases and check thresholds | [Autotest settings](#autotest-settings) |

`car.tscn` points the car at its setup file (`Car.setup`); a car without one stops at startup. Every other script loads its file through an exported `settings` variable (`race` in the driving scene), preloaded by default: a scene or a script can point a node at another file, for instance a second engine sound or a weaker computer driver, without touching the code.

What stays in the code: unit conversions (3.6 between m/s and km/h, 9.8 m/s² for g), the shapes of the formulas themselves, the input bindings (`drivers/input_setup.gd`, see [Controls and drivers](#controls-and-drivers)), and the defaults of the shader uniforms in `shaders/*.gdshader` (road markings and ground grid), which the scripts override where a setting exists.

## Conventions

- **Units**: SI throughout: meters, kilograms, seconds, newtons, radians inside the code (degrees only in exported settings whose name says so), rpm for the engine.
- **Car frame**: Godot's Y is up. The car's front is **+Z** and its left is **+X**, as exported by the configurator. A camera looks along its own −Z, so a camera looking forward from the car is turned by π around Y.
- **Steering sign**: `controls.steer` is +1 for full right. The road wheels turn by `−steer × max_steer_angle` around Y (a positive Y rotation turns +Z towards +X, i.e. left).
- **Physics step**: 240 ticks per second (`physics/common/physics_ticks_per_second`), at most 16 steps per rendered frame. The car is stiff (springs, tyres): a lower rate makes the suspension and the wheel spin unstable.
- **Physics engine**: Jolt. It only integrates the car body and resolves collisions; suspension, tyres, drivetrain and aerodynamics are computed in GDScript and applied as forces.

## Car model pipeline

The configurator (`tools/car-configurator`) is the single source of the car's 3D model. A car is a JSON file of parameters; `npm run glb -- cars/<car>.json ../../game/assets/cars/<car>.glb` writes a glTF binary that Godot imports as a scene.

- The glb is in meters, Y up, front towards +Z.
- Every breakable part is a node; its settings are glTF *extras*, which Godot keeps as the node's `extras` metadata (`node.get_meta(&"extras")`).
- Wheels are nodes named `Wheel_*` whose extras hold `part = "wheel"`, `axle`, `side` (`"L"` or `"R"`), `radius`, `steer` and `driven`. Each wheel's parent is its upright: the car moves the upright for suspension travel and steering, and rotates the wheel node itself around X for the spin.
- The driver is a node named `Driver`; its origin sits at the base of the helmet. The cockpit camera uses it (see [Camera](#camera)).
- `scenes/showroom.tscn` shows an imported car and prints its part hierarchy with the extras, which is the quickest way to check an export.

## Car physics

Code: `vehicle/car.gd` (`Car`, a `RigidBody3D`), `vehicle/wheel.gd` (per-wheel state), `vehicle/tyre_model.gd`, `vehicle/car_setup.gd` (all the tuning values, a `Resource`), `vehicle/car_controls.gd` (inputs).

Each physics step runs, in order: gearbox, suspension, tyres and drivetrain, aerodynamics, then the visual update of the wheels.

### Body

- Mass and inertia come from `CarSetup` (`mass`, `inertia`, a diagonal tensor in kg·m²).
- The center of mass is set by hand: height `cg_height`, and along Z between the rear and front axles so that the front carries `front_weight` of the weight.
- Godot's default damping is **replaced by 0** (linear and angular). Left at its default (0.1), it acted as a hidden drag of about 3.7 kN at 300 km/h and capped the top speed at 223 km/h. Drag and rolling resistance are modeled explicitly instead.
- The collision shape (`car.tscn`) is a box, 0.8 × 0.5 × 4.4 m, centered 0.4 m up. Each wheel adds a box of its width and about its diameter, raised `wheel_box_clearance` (15 cm) off the ground (`_add_wheel_box`). The wheels touch the ground only through their rays; the boxes keep them out of walls and rails. Without them a wheel could ride onto a guard rail, and its ray then threw the car into the air (see the travel and damper caps below).
- `can_sleep` is off so the car never freezes.

### Suspension

One ray per wheel, cast along the car's down axis from an anchor `anchor_height` (0.25 m) above the wheel center, over `anchor_height + droop + radius`.

- **Compression** is measured from the static position: `static_compression + anchor_height − (hit distance − radius)`. The static compression is the one that holds the static load: `static_load / spring_rate`, with the static load split by `front_weight` between the axles.
- **Spring and damper**: `load = k·compression + c·(compression rate)`. The damper rate is derived from the damping ratio: `c = 2·ζ·√(k·m_corner)`, with `m_corner` the static load over g. Raise `damping_ratio` for a car that settles faster and bounces less, lower it for more grip on bumps.
- **Bump stop**: beyond `bump_travel` (5 cm) of compression past static, the stiffness rises by `bump_stiffness × k` (10 times), so the car never bottoms out through the ground.
- **Travel cap**: the compression never exceeds static + `max_travel` (8 cm). A ray that finds the ground higher (a wheel over a kerb or a rail) is clamped there: anything higher is for the collision shapes.
- **Damper speed cap**: the compression rate fed to the damper is clamped to ±`max_damper_speed` (2 m/s). A real damper saturates, and a ray jumping onto an obstacle would otherwise read as an enormous speed in a single step. Before both caps, grazing the bridge rail at 150 km/h sent the car up to 68 m.
- **Droop**: without contact, the wheel hangs `droop` below its static position.
- **Anti-roll bars**: on each axle, `rate × (compression_left − compression_right)` of load moves from the less compressed wheel to the more compressed one. A stiffer front bar gives more understeer, a stiffer rear bar more oversteer.
- Loads are clamped at 0: a tyre cannot pull the car down.
- **Visuals**: the upright moves by the travel (clamped between −droop and the bump stop) and turns by the steering angle.

### Tyres

`TyreModel.force(slip_ratio, slip_tan, load, width, setup)` returns the force in the contact patch: x along the wheel's heading (positive pushes forward), y sideways (positive to the wheel's left, opposing a slide to the right).

- **Slips**: `slip_ratio = (ω·r − v_x) / ref` and `slip_tan = v_y / ref`, with `ref = max(|v_x|, slip_speed_floor)`. The floor (5 m/s) keeps the slips finite at a standstill; below it the tyre behaves like a viscous damper, which holds the car still.
- **Combined slip** (similarity method): both slips are normalized by their peaks (`peak_slip_ratio`, `peak_slip_angle`), then combined into one magnitude `s = √(sx² + sy²)`. A single curve gives the force magnitude, shared between both directions by the ratio of the normalized slips: a tyre braking hard has less left for cornering.
- **Curve**: `sin(C·atan(B·s))` with `B = tan(π / 2C)`, so it peaks at 1 for `s = 1`, then drops towards `sin(C·π/2)`. C blends from `tyre_shape_longitudinal` (1.4: 81 % of the peak left when spinning or locked) to `tyre_shape_lateral` (1.25: 92 % left in a full slide) by the lateral share of the slip, `sy² / s²`. A tyre loses more spinning or locked than sliding sideways. A single shared curve (C = 1.5, 71 % both ways) made a car that started to slide lose its rear at once.
- **Peak force**: `μ·load`, where `μ = grip × (1 − load_sensitivity × (load / nominal − 1))`, floored at half the grip. Load sensitivity makes a loaded tyre less efficient, which is what makes weight transfer matter (and anti-roll bars work). The nominal load scales with the tyre width: `nominal = nominal_load × width / reference_width`. A wider tyre spreads its load over a larger contact patch and loses less grip to load: the 0.4 m rear tyres of the prototype against 0.3 m at the front. The width comes from the wheel extras.
- **Contact frame**: the heading is projected on the ground plane given by the ray's hit normal; the lateral axis is `normal × forward`. The velocity of the contact point includes the body's rotation (`v + ω × (p − center_of_mass)`).
- The force applied at the contact point is `forward·Fx + lateral·Fy + up·load`.

### Wheel spin and drivetrain

- **Engine**: `torque_curve` (points of rpm and N·m, linearly interpolated by `CarSetup.torque_at`, flat beyond the ends) times the throttle. Above `redline_rpm` the torque is cut; with the throttle released above idle + 500 rpm, `engine_brake` N·m holds the car back.
- **Torque curve**: a racing engine is weak low in its rev range: 110 N·m at 3 000 rpm (30 % of the peak), 220 at 6 000, 370 at 11 500. The previous curve (250 N·m at 4 000 rpm) broke the rear loose at part throttle in first-gear corners.
- **rpm** follows the driven wheels, `|average driven spin × total ratio| × 60 / 2π`, while the clutch is locked.
- **Clutch**: it slips when the wheels would drag the engine below `idle_rpm` (starting, or a stop). It then holds the engine at `idle_rpm + throttle × (launch_rpm − idle_rpm)` (up to 8 000 rpm at full throttle), passes the engine torque at that speed, and decouples the engine inertia from the wheels. It locks again once the wheels reach that speed.
- **Torque to the wheels**: `engine_torque × gear_ratio × final_drive × efficiency`, split evenly between driven wheels (open differential without slip transfer).
- **Inertia**: with the clutch locked, each driven wheel adds its share of the engine inertia seen through the gearbox, `engine_inertia × ratio² / driven_count`. Low gears therefore accelerate the wheels more slowly.
- **Spin integration** is implicit: the tyre force reacts so strongly to spin that an explicit step oscillates. The tyre force's slope with respect to spin is measured numerically (a nudge of `spin_epsilon` = 0.05 rad/s) and added to the inertia for the step: `ω += dt·(T − Fx·r) / (I + dt·stiffness)`.
- **Brakes and rolling resistance** act as a torque that slows the spin towards 0 without reversing it (`_apply_brake`): `brake × brake_torque + rolling_resistance × load × radius`. Rolling resistance is what keeps a car at rest still on a slope and slows a coasting car.

### Gearbox

Automatic, in `Car._update_gearbox`, deciding as a driver would:

- **Road rpm**: decisions use `road_rpm(g)`, the engine speed that the car's road speed gives in gear g when the driven wheels grip: `|speed| / driven_radius × gear_ratio × final_drive × 60 / 2π`. They ignore the actual engine speed, which spinning wheels raise without the car going faster. Deciding on it, a flat-out start ended in fifth gear at 10 km/h. Now a spinning car stays in its gear and runs on the rev limiter until the wheels grip.
- **Up** a gear when the road rpm in the current gear exceeds `upshift_rpm` (13 800 rpm).
- **Down** a gear when the road rpm falls below `downshift_rpm` (7 500 rpm, low so the car doesn't drop to first while braking into a corner), provided the lower gear's road rpm stays below `upshift_rpm` (no shift straight back up).
- **Shift time**: a change takes `shift_time` (60 ms), during which the engine's drive is cut, as on a sequential racing gearbox; the new gear engages at the end.
- **Rev limiter**: at `redline_rpm` (14 500) the engine torque is cut, which lets spinning wheels slow down.

Flat out from a standstill, the car stays in first up to about 113 km/h, the wheels spinning less and less (138 % slip at 50 km/h, 19 % at 100 km/h).

**Reverse**: at a stop (below `stop_speed`, 0.5 m/s), holding the brake pressed (above `pedal_pressed`, 0.5) with the throttle released (below `pedal_released`, 0.1) for `reverse_delay` (0.4 s) engages reverse. In reverse the pedals swap: brake drives, throttle brakes. The throttle pressed at a stop, brake released, goes back to first. These thresholds are general physics settings.

### Aerodynamics

- **Downforce**: `½·ρ·v²·lift_area`, along the car's down axis, split between points over the front and rear axles by `aero_front_share`. More front share sharpens the turn-in at speed.
- **Drag**: `½·ρ·|v|²·drag_area`, opposite to the velocity, at the center of mass. With the current values the car tops out around 305 km/h in sixth.

### General physics settings

Shared by every car: `vehicle/physics_settings.gd` (`PhysicsSettings`, a `Resource`) declares them, `settings/physics.tres` holds their values, and `Car.physics` loads that file. This table is the reference for what each one does; keep it in step with the file.

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Suspension | `anchor_height` | 0.25 m | Height of the ray's start above the wheel center, inside the body. The ray reaches `anchor_height + droop + radius` down. |
| | `bump_travel` | 0.05 m | Upward travel from static ride height before the bump stop. |
| | `bump_stiffness` | 10 | Bump stop stiffness, as a multiple of the spring rate: the car never bottoms out through the ground. |
| | `max_travel` | 0.08 m | Largest upward travel, bump stop included. A ray that finds the ground higher (a wheel over a kerb or a rail) is clamped there; anything higher is for the collision shapes. Must stay below `wheel_box_clearance`. |
| | `max_damper_speed` | 2 m/s | Damper speed limit. A real damper saturates, and a ray jumping onto an obstacle would otherwise read as an enormous speed in a single step. |
| Gearbox automation | `stop_speed` | 0.5 m/s | Below it the car counts as stopped, for engaging reverse or first gear. |
| | `pedal_pressed` | 0.5 | Pedal position above which a pedal counts as pressed. |
| | `pedal_released` | 0.1 | Pedal position below which a pedal counts as released. |
| | `reverse_delay` | 0.4 s | How long the brake must be held at a stop before reverse engages. |
| Collision | `wheel_box_clearance` | 0.15 m | Gap between the bottom of a wheel and its collision box, so the boxes never touch flat ground. |
| Numerics | `spin_epsilon` | 0.05 rad/s | Nudge used to measure how fast the tyre force changes with wheel spin, for the implicit spin integration. |

Before `max_travel`, `max_damper_speed` and the wheel boxes, grazing the bridge rail at 150 km/h sent the car up to 68 m.

### Tuning values

Values of `settings/cars/prototype-01.tres` (`CarSetup`, prototype 01); keep this table in step with the file:

| Group | Parameter | Value | Effect |
| --- | --- | --- | --- |
| Body | `mass` | 600 kg | |
| | `front_weight` | 0.45 | Share of the weight on the front axle |
| | `cg_height` | 0.28 m | Higher: more weight transfer, more roll |
| | `inertia` | (1000, 1100, 180) kg·m² | Pitch, yaw, roll |
| Springs | `spring_rate_front` / `rear` | 150 000 / 170 000 N/m | Stiffer: less travel, quicker response |
| | `damping_ratio` | 0.45 | Fraction of critical damping |
| | `anti_roll_front` / `rear` | 40 000 / 30 000 N/m | Balance between understeer and oversteer |
| | `droop` | 0.05 m | Hanging travel without contact |
| Tyres | `grip` | 1.7 | Friction coefficient at nominal load |
| | `load_sensitivity` | 0.1 | Loss of μ per nominal load of extra load |
| | `nominal_load` | 3 000 N | At `reference_width` |
| | `reference_width` | 0.3 m | Nominal load scales with the tyre width |
| | `peak_slip_ratio` | 0.10 | Longitudinal slip of peak force |
| | `peak_slip_angle` | 0.10 (tan) | About 5.7° |
| | `tyre_shape_longitudinal` | 1.4 | Drop after the peak: 81 % left spinning or locked |
| | `tyre_shape_lateral` | 1.25 | 92 % left in a full slide |
| | `rolling_resistance` | 0.015 | |
| | `slip_speed_floor` | 5 m/s | |
| Steering | `max_steer_angle` | 20° | |
| Engine | `torque_curve` | 110 N·m at 3 000 rpm, 220 at 6 000, 320 at 9 000, 370 at 11 500, 355 at 13 500, 320 at 14 500 | |
| | `idle_rpm` / `redline_rpm` | 3 000 / 14 500 | |
| | `launch_rpm` | 8 000 | Engine speed held by the slipping clutch at full throttle |
| | `engine_brake` | 50 N·m | |
| | `engine_inertia` | 0.15 kg·m² | |
| Gearbox | `gear_ratios` | 2.93, 2.2, 1.75, 1.45, 1.22, 1.05 | |
| | `reverse_ratio` | 3.0 | |
| | `final_drive` | 5.4 | |
| | `efficiency` | 0.9 | |
| | `upshift_rpm` / `downshift_rpm` | 13 800 / 7 500 | Compared with the road rpm |
| | `shift_time` | 0.06 s | Drive cut during a gear change |
| Wheels | `wheel_inertia_front` / `rear` | 0.9 / 1.2 kg·m² | |
| Brakes | `brake_torque_front` / `rear` | 2 600 / 1 900 N·m | Balance 58 % front |
| Aero | `lift_area` | 3.0 m² | Downforce coefficient × area |
| | `drag_area` | 1.1 m² | Drag coefficient × area |
| | `aero_front_share` | 0.45 | |
| | `air_density` | 1.225 kg/m³ | |

Tuning tips:

- **Too much understeer**: lower the front anti-roll bar, raise the rear one, move `aero_front_share` forward, or raise `front_weight`.
- **Snap oversteer**: lower `tyre_shape_lateral` (gentler drop after the peak) or raise `peak_slip_angle` (a wider peak).
- **Wheelspin that runs away**: lower `tyre_shape_longitudinal`; a spinning tyre that keeps less force leaves more torque to spin it further.
- **Wheelspin out of slow corners**: lower the first gear ratios or the low-rpm torque.
- **Brakes lock**: lower the brake torques, or move the balance towards the axle that doesn't lock.
- **Car bounces**: raise `damping_ratio`. **Car bottoms out**: raise the springs.

## Wheelspin cues

A slide is shown and heard, so the driver knows the tyres have let go. Both nodes are children of the car scene (`car.tscn`) and read the car's state each frame. Every car gets them.

- **Engine sound** (`vehicle/engine_sound.gd`, `EngineSound`, an `AudioStreamPlayer3D` behind the driver): synthesized live through an `AudioStreamGenerator` at 22 050 Hz. The tone is the V10's firing frequency, `rpm / 60 × 5` (1 000 Hz at 12 000 rpm), with harmonics 2 to 4 (amplitudes 0.6, 0.35, 0.2) and a half-order component (0.25). The volume goes from 0.18 with the throttle closed to 0.45 fully open, and drops on overrun. The tone follows the rpm with a 1/30 s lag and the volume the throttle with a 1/12 s lag. Wheelspin sends the rpm, and the tone, to the limiter.
- **Tyre smoke** (`vehicle/tyre_effects.gd`, `TyreEffects`): one `CPUParticles3D` per wheel at its contact point, puffing while `Wheel.slip_speed` (the contact patch's sliding speed: wheelspin, lock and sideways slide together, `|(ω·r − v_x, v_y)|`) exceeds 3 m/s. The puffs are soft gray billboards (48 per wheel, 1.6 s lifetime) that rise, grow and fade, in world coordinates so they trail behind.
- **Tyre squeal** (same node): white noise through a state-variable band-pass filter (resonance 12). Its volume grows from 0 at 1.5 m/s of sliding to 0.35 at 10 m/s on the fastest sliding wheel, and its pitch from 700 to 1 100 Hz.
- **Warning lights** (race overlay): SPIN while a driven wheel's slip ratio exceeds 1.5 × `peak_slip_ratio`, LOCK while a wheel's is below the opposite.

A `--write-movie` render with a .png path also writes the sound as a .wav, which is how the sound is checked without listening. A flat-out start rose from about 250 Hz at idle to about 1 000 Hz while the wheels spun.

### Engine sound settings

`settings/sounds/v10.tres` (`EngineSoundSettings`, declared in `vehicle/engine_sound_settings.gd`), loaded by `EngineSound.settings`. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Tone | `pulses_per_turn` | 5 | Firing pulses per crankshaft turn: half the cylinders of a four-stroke (5 for a V10). |
|  | `harmonics` | 1, 0.6, 0.35, 0.2 | Amplitudes of the firing frequency and its harmonics (1×, 2×, 3×…). |
|  | `half_order` | 0.25 | Amplitude of the half-order component: the roughness of the crank. |
| Volume | `idle_level` | 0.18 | Volume with the throttle closed (0 to 1). |
|  | `full_level` | 0.45 | Volume with the throttle fully open (0 to 1). |
|  | `overrun_factor` | 0.8 | Volume on overrun (engine braking), as a share of idle_level. |
|  | `unit_size` | 8 m | Distance at which the sound is heard at full volume. |
| Response | `rpm_response` | 30 1/s | How fast the tone follows the rpm. |
|  | `level_response` | 12 1/s | How fast the volume follows the throttle. |
| Synthesis | `mix_rate` | 22050 Hz | Sample rate of the generated sound. |
|  | `buffer_length` | 0.1 s | Length of the audio buffer: shorter reacts faster, longer is safer against gaps. |

### Tyre effects settings

`settings/tyre_effects.tres` (`TyreEffectsSettings`, declared in `vehicle/tyre_effects_settings.gd`), loaded by `TyreEffects.settings`. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Smoke | `smoke_slip` | 3 m/s | Sliding speed of a contact patch above which its tyre smokes. |
|  | `smoke_amount` | 48 puffs | Number of puffs alive at once per wheel. |
|  | `smoke_lifetime` | 1.6 s | Lifetime of a puff. |
|  | `smoke_spread` | 45 degrees | Spread of the puffs around the vertical. |
|  | `smoke_speed_min` | 0.3 m/s | Slowest initial speed of a puff. |
|  | `smoke_speed_max` | 1.2 m/s | Fastest initial speed of a puff. |
|  | `smoke_rise` | 0.5 m/s² | Upward acceleration of the puffs. |
|  | `smoke_damping_min` | 0.5 m/s² | Lowest slowdown of a puff. |
|  | `smoke_damping_max` | 1 m/s² | Highest slowdown of a puff. |
|  | `smoke_size_min` | 0.8 m | Smallest size of a puff at the end of its life. |
|  | `smoke_size_max` | 1.4 m | Largest size of a puff at the end of its life. |
|  | `smoke_size_start` | 0.4 | Size of a puff when it appears, as a share of its final size. |
|  | `smoke_color` | (0.85, 0.86, 0.87, 0.55) | Color of a new puff (it fades to transparent). |
| Squeal | `squeal_start` | 1.5 m/s | Sliding speed at which the squeal starts. |
|  | `squeal_full` | 10 m/s | Sliding speed at which the squeal reaches full volume. |
|  | `squeal_level` | 0.35 | Squeal volume at full slide (0 to 1). |
|  | `squeal_pitch_low` | 700 Hz | Squeal pitch at the start of a slide. |
|  | `squeal_pitch_high` | 1100 Hz | Squeal pitch at full slide. |
|  | `squeal_resonance` | 12 | Sharpness of the squeal filter (higher is more tonal). |
|  | `squeal_gain` | 4 | Gain applied after the filter. |
|  | `level_response` | 15 1/s | How fast the squeal volume follows the slide. |
|  | `unit_size` | 8 m | Distance at which the squeal is heard at full volume. |
|  | `mix_rate` | 22050 Hz | Sample rate of the squeal. |
|  | `buffer_length` | 0.1 s | Length of the audio buffer. |

## Controls and drivers

- `drivers/input_setup.gd` (`InputSetup.register()`) declares the input actions in code, so the project file stays free of input bindings: `accelerate`, `brake`, `steer_left`, `steer_right`, `reset_car`, `switch_camera`, `toggle_telemetry`, `toggle_minimap` (keys and buttons in the README).
- A driver is a node that writes a car's `CarControls` every physics step.
- `PlayerDriver`: triggers and stick read as is; keyboard steering moves towards the key's target at 3 locks/s and back to center at 5 locks/s. The steering range narrows with speed, down to 35 % at 70 m/s, since a key or a stick can't dose small angles at high speed like a wheel can.
- `TrackDriver`: the computer driver (`--driver=ai`), see [Computer driver](#computer-driver).
- `AutotestDriver`: see [Checks](#checks).
- The keyboard gives the throttle and brake at 0 or 100 %. At full throttle in first or second gear the engine pushes about twice what the rear tyres transmit, as on a real single-seater: the car is traction-limited at low speed, and full throttle out of a slow corner spins it. A gamepad trigger doses the throttle.

### Player driver settings

`settings/player_driver.tres` (`PlayerDriverSettings`, declared in `drivers/player_driver_settings.gd`), loaded by `PlayerDriver.settings`. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Keyboard steering | `key_steer_rate` | 3 full locks per second | Speed of the keyboard steering towards the key's lock. |
|  | `key_return_rate` | 5 full locks per second | Speed of the keyboard steering back to center. |
| Gamepad | `pad_deadzone` | 0.08 | Stick deflection below which the gamepad steering is ignored (0 to 1). |
| Steering range | `steer_range_speed` | 70 m/s | Speed at which the steering range reaches its minimum. |
|  | `steer_range_min` | 0.35 | Share of the steering range kept at steer_range_speed: a key or a stick cannot dose small angles at speed like a wheel can. |

## Camera

Code: `camera/car_camera.gd` (`CarCamera`). C or Y switches views.

- **Chase**: behind and above the car (`chase_offset`, 6 m back, 1.5 m up). Only the heading is smoothed (`chase_stiffness`), so the camera keeps its distance at any speed and swings behind the car in a turn; it ignores roll and pitch so the horizon stays level.
- **Cockpit**: the eye is at the model's `Driver` node plus `eye_offset` (12.5 cm up, 6 cm forward: inside the helmet at visor height), looking forward with a `cockpit_tilt` of 3° down. The driver node is hidden in this view. Without a driver node, `cockpit_offset` gives the eye position in the car's frame.
- **Field of view**: `base_fov` (60°) plus up to `speed_fov` (12°) at `speed_fov_speed` (300 km/h), for the sense of speed.

### Camera settings

`settings/camera.tres` (`CameraSettings`, declared in `camera/camera_settings.gd`), loaded by `CarCamera.settings`. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Chase | `chase_offset` | (0, 1.5, -6) m | Position of the chase camera relative to the car, in its smoothed heading frame (front is +Z). |
|  | `chase_stiffness` | 4 1/s | How fast the chase camera swings behind the car when it turns (higher is stiffer). |
|  | `chase_look_ahead` | 3 m | Distance ahead of the car that the chase camera looks at. |
|  | `chase_look_height` | 0.6 m | Height above the car origin that the chase camera looks at. |
| Cockpit | `eye_offset` | (0, 0.125, 0.06) m | Eye position relative to the driver node of the car model (its origin sits at the base of the helmet), in the car's frame. |
|  | `cockpit_offset` | (0, 0.68, 0.1) m | Eye position used when the model has no driver node, in the car's frame. |
|  | `cockpit_tilt` | 3 degrees | Downward tilt of the gaze in the cockpit view. |
| Field of view | `base_fov` | 60 degrees | Field of view at rest. |
|  | `speed_fov` | 12 degrees | Extra field of view at speed_fov_speed, for the sense of speed. |
|  | `speed_fov_speed` | 300 km/h | Speed at which the extra field of view is reached. |

## Telemetry

`ui/telemetry.gd` (`Telemetry`, a `CanvasLayer`), toggled with F3, T or Back: speed, gear, rpm, engine torque, pedals, steering, downforce, then per wheel the load, suspension travel, spin, slip ratio, slip angle and tyre forces. `Telemetry.describe(car)` builds the same text for the autotest trace. It refreshes `telemetry_refresh_rate` times a second (10) and shares the look of the race overlay ([Overlay settings](#overlay-settings)).

## Scenes

- `scenes/driving_scene.gd` is shared by the driving scenes: it connects the camera and telemetry to the car, adds the driver, and, when the scene has a child named `Track`, spawns the car on it, makes resets put the car back on the nearest stretch of road (`Car.reset_provider`), and adds a lap timer and the race overlay. It registers the input actions, whoever drives. User arguments: `--autotest`, `--camera=cockpit`, `--spawn=<m>`, `--driver=ai`.
- `scenes/figure_eight.tscn` (main scene): the figure-eight circuit.
- `scenes/test_ground.tscn`: a flat 6 km grid (thin lines every meter, thick ones every 10 m, from `shaders/grid_ground.gdshader`), used by the autotest.
- `scenes/showroom.tscn`: an imported car on a plain floor, with an orbit camera; `-- --angle=<degrees>` holds a fixed view.

### Showroom settings

`settings/showroom.tres` (`ShowroomSettings`, declared in `scenes/showroom_settings.gd`), loaded by the showroom script (`settings`). Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Orbit | `orbit_speed` | 0.25 rad/s | Turning speed of the camera around the car. |
|  | `orbit_distance` | 8 m | Horizontal distance from the camera to the car. |
|  | `orbit_height` | 2.6 m | Height of the camera. |
|  | `start_angle` | 0.8 rad | Angle of the camera at start. |
|  | `look_height` | 0.35 m | Height of the point the camera looks at. |

### Lighting

The scenes share the configurator's lighting, calibrated by sampling pixels of both renders (they agree within 4/255):

- sun `Transform3D(0.6, −0.651, 0.465, 0, 0.581, 0.814, −0.8, −0.488, 0.349, 4, 7, 3)`, energy 0.5, shadows up to 80 m;
- ambient light color (0.58, 0.6, 0.62), energy 0.27;
- sky background (0.79, 0.83, 0.87); showroom floor albedo (0.663, 0.678, 0.702), roughness 1.

## Figure-eight circuit

Code: `track/figure_eight_track.gd` (`FigureEightTrack`), `shaders/road.gdshader`. The whole circuit is generated in `_ready` from its settings ([Circuit settings](#circuit-settings)).

- **Centerline**: a lemniscate of Gerono, `x = a·cos t, z = b·sin 2t`, with `a` = `half_length` (400 m) and `b` = `half_width` (100 m). The ends have a radius of `4b²/a` (100 m); the straights cross at the origin at `2·atan(2b/a)` (53°). The lap is 1 902 m.
- **Sampling**: the curve is sampled finely (8 192 points from `start_t`), measured, then resampled every `sample_step` (about 2 m, adjusted to divide the lap). Distances along the lap (`s`) start at 0 on the start line, at `t = 3π/2 − 0.4`, on the straight that passes under the bridge.
- **Bridge**: the road height is a bell curve of `s`, `bridge_height · exp(−½·(d / bridge_spread)²)`, where `d` is the distance along the lap to the crossing at `t = π/2` (`bridge_s`, 1 122 m). With 7 m and a spread of 100 m, the steepest slope is 4.2 % and the clearance under the deck 6.4 m. The ramps are long, so the crest is gentle: at 80 m/s its curvature costs about 4.5 m/s² of load, well below gravity plus downforce.
- **Road deck**: one mesh with two surfaces: the top (road shader), and the sides and underside (concrete, `deck_thickness` 0.6 m). The deck is `road_width` (12 m) plus a `shoulder_width` (1 m) on each side. The collision shape is a trimesh of the same triangles, with backface collision on.
- **Guard rails** (`_build_rails`): one convex box per centerline segment on each edge, 0.9 m high and 0.2 m thick, sunk 0.1 m into the deck and overlapping the next box by 0.1 m, wherever the road is higher than `rail_min_height` (0.1 m, below the wheel boxes' clearance, so no deck edge can catch a wheel). They are drawn with a MultiMesh of the same boxes. Their friction is low (`rail_friction` 0.1) so a car scrapes along. Convex boxes push a car back sideways; thin triangle walls let it sink in and could give it the top face's upward normal.
- **Pillars**: cylinders of 0.6 m radius every `pillar_spacing` (30 m) where the road is higher than 1.5 m, skipped within 9 m (half the deck plus 2 m) of the road passing underneath. They have collision.
- **Ground**: a grass field (the grid shader in greens) 600 m larger than the eight, 2 cm below the road.
- **Triangle winding**: Godot's front faces are clockwise. `_triangle` orders each triangle from the normals it is given, so geometry code only has to provide the right normals.
- **Road shader**: UV.x is the lateral offset from the centerline in meters, UV.y the distance along the lap. It paints asphalt, white edge lines (0.25 m) inside the road edges, the concrete shoulder, and a checkered start line (0.5 m squares over 1.5 m).
- **API**: `point_at(s)`, `tangent_at(s)`, `spawn_transform(s)` (on the centerline, facing the direction of travel), `nearest_s(position, hint, window)` (without a hint, a search over all samples; with a recent result as hint, only the samples within `window`, `search_window` (60 m) by default: cheap enough for every frame, and it stays on the right pass at the crossing), and `spawn_near(position)` (used for resets).

### Circuit settings

One file per circuit of this kind: another eight is another file. `settings/tracks/figure_eight.tres` (`FigureEightSettings`, declared in `track/figure_eight_settings.gd`), loaded by `FigureEightTrack.settings`. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Shape | `half_length` | 400 m | Half the length of the eight (a in x = a·cos t). |
|  | `half_width` | 100 m | Half the width of the eight (b in z = b·sin 2t). |
|  | `start_t` | 4.31238898038469 rad | Position of the start line on the curve (parameter t): 3π/2 − 0.4, on the straight that passes under the bridge. |
|  | `fine_samples` | 8192 points | Points used to measure the curve. |
|  | `sample_step` | 2 m | Distance between centerline samples (adjusted to divide the lap). |
| Bridge | `bridge_height` | 7 m | Height of the road surface at the top of the bridge. |
|  | `bridge_spread` | 100 m | Spread of the bridge ramps (standard deviation of the bell curve); the steepest slope is bridge_height / (bridge_spread·√e). |
|  | `other_pass_distance` | 100 m | Distance along the lap beyond which a stretch of road counts as the other pass of the crossing. |
| Road | `road_width` | 12 m | Width of the road between its edge lines. |
|  | `shoulder_width` | 1 m | Concrete shoulder outside each edge line. |
|  | `deck_thickness` | 0.6 m | Thickness of the road deck. |
|  | `spawn_height` | 0.02 m | Height above the road at which a car is placed. |
|  | `concrete_color` | (0.6, 0.6, 0.58, 1) | Color of the deck sides, underside and pillars. |
|  | `material_roughness` | 0.9 | Roughness of the concrete and rail materials (0 glossy to 1 matte). |
| Guard rails | `rail_min_height` | 0.1 m | Guard rails line the road where it is higher than this above the grass. |
|  | `rail_height` | 0.9 m | Height of the guard rails. |
|  | `rail_thickness` | 0.2 m | Thickness of the guard rails. |
|  | `rail_sink` | 0.1 m | Depth of the rail boxes into the deck. |
|  | `rail_overlap` | 0.1 m | Overlap of a rail box on the next one, so there is no seam to catch on. |
|  | `rail_friction` | 0.1 | Friction of the guard rails: low, so a car touching one scrapes along. |
|  | `rail_color` | (0.78, 0.79, 0.8, 1) | Color of the guard rails. |
| Pillars | `pillar_min_height` | 1.5 m | Pillars hold the bridge where it is higher than this. |
|  | `pillar_spacing` | 30 m | Distance between pillars. |
|  | `pillar_radius` | 0.6 m | Radius of a pillar. |
|  | `pillar_clearance` | 2 m | Distance kept between a pillar and the edge of the road passing beneath. |
| Ground | `ground_margin` | 300 m | Grass beyond the eight on each side. |
|  | `ground_depth` | 0.02 m | Depth of the grass below the road. |
|  | `grass_color` | (0.33, 0.45, 0.24, 1) | Base color of the grass. |
|  | `grass_line_color` | (0.3, 0.42, 0.22, 1) | Color of the 1 m grid lines on the grass. |
|  | `grass_major_color` | (0.38, 0.5, 0.28, 1) | Color of the 10 m grid lines on the grass. |
| Numerics | `search_window` | 60 m | Distance around a recent position searched for the car's place along the lap. |

## Lap timing

`track/lap_timer.gd` (`LapTimer`) follows a car's distance along the lap every physics step. A lap counts when the car crosses the start line forward (the distance wraps from the end of the lap to its start) after covering `lap_min_coverage` (90 %) of the lap since the last crossing; the first crossing starts the timing, as the car spawns `spawn_distance` (8 m) behind the line. A move longer than `lap_jump` (30 m) in one step is a reset: the lap under way is still timed but marked void, and not kept as last or best.

### Race settings

`settings/race.tres` (`RaceSettings`, declared in `track/race_settings.gd`), loaded by the driving scene (`race`), which hands it to the lap timer (`LapTimer.settings`). Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Start | `spawn_distance` | -8 m | Distance along the lap where the car starts, negative behind the start line. |
| Lap timing | `lap_min_coverage` | 0.9 | Share of the lap the car must cover between two crossings of the line for a lap to count. |
|  | `lap_jump` | 30 m | A move along the track longer than this in one step is a reset, which voids the lap. |

## Race overlay

`ui/hud.gd` (`Hud`, a `CanvasLayer`) shows the lap times in the top right corner (lap number, time of the lap under way, marked "(void)" after a reset, last and best laps), the SPIN and LOCK warning lights at the top center (see [Wheelspin cues](#wheelspin-cues)), and the minimap in the bottom right corner (`minimap_size`, 300 × 260 px).

`ui/minimap.gd` (`Minimap`, a `Control` that draws itself):

- the road is a polyline of points every 8 m; the stretches higher than 1 m are drawn last with a dark outline, so the bridge reads as passing over the road beneath; a yellow tick marks the start line and a yellow arrow the car;
- screen x is −world x and screen y is −world z, so the car's left is the screen's left when it heads up;
- **fixed** mode fits the whole track; **rotating** mode centers the car with its heading up, showing `minimap_range` (450 m) to the edge; `minimap_rotating` sets the mode at start, M or the D-pad up switches. The rotating map is clipped to its frame (`clip_contents`).

### Overlay settings

`settings/hud.tres` (`HudSettings`, declared in `ui/hud_settings.gd`), loaded by `Hud.settings`, which hands it to the minimap, and `Telemetry.settings`. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Panels | `panel_color` | (0.05, 0.06, 0.07, 0.78) | Background of the overlay panels (red, green, blue, opacity). |
|  | `font_names` | Consolas, Menlo, monospace | Fonts of the overlay text, the first one installed wins. |
|  | `panel_padding` | 10 px | Space between a panel edge and its text. |
|  | `panel_corner` | 6 px | Corner radius of the panels. |
|  | `text_color` | (0.9, 0.93, 0.95, 1) | Color of the overlay text. |
|  | `screen_margin` | 12 px | Distance from the screen edges to the panels. |
| Lap times | `lap_font_size` | 18 px | Text size of the lap times. |
| Warning lights | `light_font_size` | 20 px | Text size of the warning lights. |
|  | `light_spacing` | 18 px | Space between the warning lights. |
|  | `light_slip_factor` | 1.5 | Slip ratio beyond which a wheel counts as spinning (or, negative, locking), as a multiple of the tyre's peak slip ratio. |
|  | `light_off` | (0.35, 0.37, 0.4, 1) | Color of a warning light that is off. |
|  | `light_spin` | (1, 0.62, 0.1, 1) | Color of the SPIN light when on. |
|  | `light_lock` | (1, 0.25, 0.2, 1) | Color of the LOCK light when on. |
| Minimap | `minimap_size` | (300, 260) px | Size of the minimap. |
|  | `minimap_rotating` | false | Mode at start: rotating (centered on the car, heading up) instead of fixed. |
|  | `minimap_range` | 450 m | Distance from the car to the edge of the minimap in rotating mode. |
|  | `minimap_fit_margin` | 12 px | Margin around the whole track in fixed mode. |
|  | `minimap_raised_height` | 1 m | Road height above which a stretch is drawn as raised (over the road beneath). |
|  | `minimap_point_step` | 8 m | Distance between the points of the drawn road. |
|  | `minimap_road_width` | 4 px | Width of the drawn road. |
|  | `minimap_outline_width` | 2 px | Width of the outline on each side of a raised stretch. |
|  | `minimap_road_color` | (0.78, 0.8, 0.82, 1) | Color of the road. |
|  | `minimap_outline_color` | (0.05, 0.06, 0.07, 1) | Outline of the raised road. |
|  | `minimap_car_color` | (0.95, 0.76, 0.19, 1) | Color of the car marker and of the start line. |
|  | `minimap_car_length` | 15 px | Length of the car marker. |
|  | `minimap_car_width` | 12 px | Width of the car marker. |
|  | `minimap_start_length` | 14 px | Length of the start line tick. |
|  | `minimap_start_width` | 2 px | Width of the start line tick. |
| Telemetry | `telemetry_font_size` | 13 px | Text size of the telemetry. |
|  | `telemetry_refresh_rate` | 10 updates per second | Refresh rate of the telemetry text. |

## Computer driver

`drivers/track_driver.gd` (`TrackDriver`), with `--driver=ai`, laps the track; it is the starting point of the AI opponent.

- **Steering**: pure pursuit towards the centerline point `aim_base` (8 m) + `aim_time` (0.5 s) of travel ahead.
- **Speed**: probes the centerline radius every `probe_step` (10 m) up to the braking distance ahead plus `horizon_extra`. Each probe allows `√(corner_grip × radius)` (13 m/s²) at the corner, so the car may go `√(v_corner² + 2 × braking × d)` now (18 m/s²), capped at `max_speed` (85 m/s). Over the target speed it brakes in proportion to the excess.
- **Pedals**: dosed like a driver: eased off at 6 travels per second while a driven wheel spins or a wheel locks beyond a slip ratio of 0.12, pressed again at 3 per second.
- It laps in 35.8 s (38.7 s for the first lap, from a standing start).

### Computer driver settings

These values make a fast, clean driver; an opponent of lesser skill gets its own file, with a lower `corner_grip`, a shorter `braking` or a slower pedal dosing. `settings/ai_driver.tres` (`TrackDriverSettings`, declared in `drivers/track_driver_settings.gd`), loaded by `TrackDriver.settings`. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Steering | `aim_base` | 8 m | Look-ahead of the steering at a standstill. |
|  | `aim_time` | 0.5 s | Extra steering look-ahead, in time of travel at the current speed. |
| Speed | `corner_grip` | 13 m/s² | Lateral acceleration the driver allows itself in corners. |
|  | `braking` | 18 m/s² | Deceleration the driver counts on to slow down before a corner. |
|  | `max_speed` | 85 m/s | Speed the driver never exceeds. |
|  | `probe_step` | 10 m | Distance between the curvature probes ahead. |
|  | `horizon_extra` | 30 m | Distance probed beyond the braking distance. |
|  | `brake_gain` | 0.4 per m/s | Brake pedal per m/s above the target speed. |
| Pedals | `traction_slip` | 0.12 | Slip ratio beyond which the driver eases off a pedal (spin or lock). |
|  | `pedal_release_rate` | 6 full travel per second | How fast the driver eases off a pedal. |
|  | `pedal_press_rate` | 3 full travel per second | How fast the driver presses a pedal again. |
|  | `pedal_min` | 0.2 | Lowest pedal position the driver eases off to. |

## Checks

### Autotest

```sh
godot --headless --path game --fixed-fps 240 res://scenes/test_ground.tscn -- --autotest
```

`AutotestDriver` drives on the flat test ground: settle, full throttle for 30 s, full braking to a stop, 3 s at rest, then a steady circle at 90 km/h with a fixed steering of 0.25 for 20 s. Like a driver, it doses the pedals: it eases off at 6 travels per second while the driven wheels spin or a wheel locks beyond a slip ratio of 0.12, and presses again at 3 per second. `--trace` prints the telemetry every second. It exits with code 1 when a check fails:

| Check | Threshold | Last result |
| --- | --- | --- |
| No NaN or infinite value | | ok |
| 0–100 km/h | under 3.5 s | 2.63 s (0–200 km/h: 5.47 s) |
| Top speed after 30 s | 290–350 km/h | 308 km/h, sixth gear |
| Braking from top speed | within 150 m | 122.6 m, 3.76 s |
| Still at rest | below 0.02 m/s | 0.00007 m/s |
| Circle at 90 km/h | above 1.2 g | 1.52 g |
| No spin in the circle | sideslip below 10° | 0.84° |

### Autotest settings

The phases and the thresholds above come from `settings/autotest.tres` (`AutotestSettings`, declared in `drivers/autotest_settings.gd`), loaded by `AutotestDriver.settings`. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Pedals | `traction_slip` | 0.12 | Slip ratio beyond which the driver eases off a pedal (spin or lock). |
|  | `pedal_release_rate` | 6 full travel per second | How fast the driver eases off a pedal. |
|  | `pedal_press_rate` | 3 full travel per second | How fast the driver presses a pedal again. |
|  | `pedal_min` | 0.2 | Lowest pedal position the driver eases off to. |
| Phases | `settle_time` | 1.5 s | Time at rest before the run starts. |
|  | `accelerate_time` | 30 s | Duration of the full-throttle phase. |
|  | `stop_speed` | 0.05 m/s | Speed at which the braking phase counts as stopped. |
|  | `rest_time` | 3 s | Duration of the rest phase. |
|  | `rest_settle` | 0.5 s | Time into the rest phase before the drift is measured. |
|  | `circle_speed` | 90 km/h | Target speed of the circle phase. |
|  | `circle_steer` | 0.25 | Steering held during the circle phase (-1 to 1, + to the right). |
|  | `circle_throttle_gain` | 0.15 per km/h | Throttle per km/h below the circle speed. |
|  | `circle_brake_gain` | 0.05 per km/h | Brake per km/h above the circle speed. |
|  | `circle_spin_throttle` | 0.5 | Share of the throttle kept while the driven wheels spin in the circle. |
|  | `circle_measure_start` | 12 s | Time into the circle phase when the measurements start. |
|  | `circle_time` | 20 s | Duration of the circle phase. |
| Checks | `max_0_100` | 3.5 s | Slowest 0-100 km/h time accepted. |
|  | `min_top_speed` | 290 km/h | Lowest speed accepted after the full-throttle phase. |
|  | `max_top_speed` | 350 km/h | Highest speed accepted after the full-throttle phase. |
|  | `max_braking_distance` | 150 m | Longest stop from top speed accepted. |
|  | `max_rest_drift` | 0.02 m/s | Fastest drift accepted at rest. |
|  | `min_circle_g` | 1.2 g | Lowest lateral acceleration accepted in the circle. |
|  | `max_circle_sideslip` | 10 degrees | Largest body sideslip accepted in the circle. |

### Renders

`--write-movie <dir>/frame.png --quit-after <frames>` records frames without a player, which is how views are checked: for example `godot --path game --fixed-fps 60 --write-movie frames/f.png --quit-after 60 -- --camera=cockpit --spawn=1080` shows the cockpit on the bridge ramp.

### Scenario scripts

One-off checks are written as SceneTree scripts outside the repository, run with `godot --headless --path game --fixed-fps 240 -s <script>`; they instantiate a scene and drive the car from `physics_frame`. Last results:

- **Guard rail**: the car thrown at the bridge rail at 5°, 15°, 30° and 60°, 150 km/h, rises at most 5 cm above the road and scrapes along (before the fixes: up to 68 m).
- **Low-speed corners**: from 40 km/h, the steering ramped to 30 % or full lock with a fixed throttle. At a third of the throttle the car holds (sideslip below 7°). At half throttle it lets go only once its speed has climbed past the grip limit of the turn. At full throttle it spins out, as a traction-limited car does.
- **Laps**: a pure-pursuit driver (`TrackDriver` before its pedal dosing) laps without leaving the road (at most 2.7 m from the centerline), vertical speed at most 3.2 m/s on the ramps, all four wheels loaded throughout.
