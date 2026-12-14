# Implementation notes

How the game is built, system by system: what each part computes, the conventions it relies on, the parameters that tune it and how to check a change. Keep this file in step with the code: a change to a system updates its section.

Deferred features are listed in [backlog.md](backlog.md).

## Where the tuning values live

Every value meant to be tuned lives in a data file under `game/settings/`, one per subject: the cars of the teams, the physics shared by all cars, the sounds, the drivers, the controls, the camera, the overlays, the circuit and the checks. [The settings guide](../game/settings/README.md), next to the files, lists them and explains each value. Each script loads its file through an exported `settings` variable, preloaded by default, so a node can be pointed at another file (a second engine sound, a weaker computer driver) without touching the code.

What stays in the code: unit conversions (3.6 between m/s and km/h, 9.8 m/s² for g), the shapes of the formulas themselves, and the defaults of the shader uniforms in `shaders/*.gdshader` (road markings and ground grid), which the scripts override where a setting exists.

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
- **Curve**: `sin(C·atan(B·s))` with `B = tan(π / 2C)`, so it peaks at 1 for `s = 1`, then drops towards `sin(C·π/2)`. C blends from `tyre_shape_longitudinal` (1.1) to `tyre_shape_lateral` (1.08) by the lateral share of the slip, `sy² / s²`; C is kept above 1.01, where B would become infinite. Both leave about 99 % of the peak past it: the force reaches a plateau, close to what racing slicks show. A tyre whose force drops past the peak feeds its own slide: the wheel that spins or slides has less force to stop it, so it slides further. Earlier values (1.4 and 1.25, 81 % and 92 % left) let wheelspin run away and the rear let go at once; a single shared curve (C = 1.5, 71 % both ways) was worse still. The peak is wide, `peak_slip_ratio` 0.12 and `peak_slip_angle` 0.14 (8°), which leaves a margin between grip and slide. The Godot addon Shift takes the same direction with a brush tyre: the force stays at its maximum past a wide peak (about 0.17 and 12°), with no drop.
- **Peak force**: `μ·load`, where `μ = grip × (1 − load_sensitivity × (load / nominal − 1))`, floored at half the grip. Load sensitivity makes a loaded tyre less efficient, which is what makes weight transfer matter (and anti-roll bars work). The nominal load scales with the tyre width: `nominal = nominal_load × width / reference_width`. A wider tyre spreads its load over a larger contact patch and loses less grip to load: the 0.4 m rear tyres of the prototype against 0.3 m at the front. The width comes from the wheel extras.
- **Contact frame**: the heading is projected on the ground plane given by the ray's hit normal; the lateral axis is `normal × forward`. The velocity of the contact point includes the body's rotation (`v + ω × (p − center_of_mass)`).
- The force applied at the contact point is `forward·Fx + lateral·Fy + up·load`.

### Wheel spin and drivetrain

- **Engine**: `torque_curve` (points of rpm and N·m, linearly interpolated by `CarSetup.torque_at`, flat beyond the ends) times the throttle. Above `redline_rpm` the torque is cut. With the throttle closed, the engine's friction and pumping losses brake it: from `engine_brake_idle` (30 N·m) at idle to `engine_brake` (80 N·m) at the rev limiter, linear in between.
- **Torque curve**: a racing engine is weak low in its rev range: 110 N·m at 3 000 rpm (30 % of the peak), 220 at 6 000, 370 at 11 500. The previous curve (250 N·m at 4 000 rpm) broke the rear loose at part throttle in first-gear corners.
- **rpm** follows the driven wheels, `|average driven spin × total ratio| × 60 / 2π`, while the clutch is locked.
- **Clutch**: it slips when the wheels would drag the engine below `idle_rpm` (starting, or a stop). It then holds the engine at `idle_rpm + throttle × (launch_rpm − idle_rpm)` (up to 8 000 rpm at full throttle), passes the engine torque at that speed, and decouples the engine inertia from the wheels. It locks again once the wheels reach that speed. Slipping with the throttle closed, it is open, as an anti-stall opens it: the engine neither drives nor brakes the wheels.
- **Torque to the wheels**: `engine_torque × gear_ratio × final_drive × efficiency`, split evenly between driven wheels (open differential without slip transfer).
- **Inertia**: with the clutch locked, each driven wheel adds its share of the engine inertia seen through the gearbox, `engine_inertia × ratio² / driven_count`. Low gears therefore accelerate the wheels more slowly.
- **Spin integration** is implicit: the tyre force reacts so strongly to spin that an explicit step oscillates. The tyre force's slope with respect to spin is measured numerically (a nudge of `spin_epsilon` = 0.05 rad/s) and added to the inertia for the step: `ω += dt·(T − Fx·r) / (I + dt·stiffness)`.
- **Brakes, rolling resistance and drivetrain drag** act as a torque that slows the spin towards 0 without reversing it (`_apply_brake`): `brake × brake_torque + rolling_resistance × load × radius`, plus `drivetrain_drag` (30 N·m, gearbox and differential losses) on the driven wheels. They keep a car at rest still on a slope and slow a coasting car.
- **Coasting**: with the throttle released from 100 km/h, the engine brakes the car down to about 23 km/h, where the clutch opens at idle in first; it then rolls free, slowed only by rolling resistance (0.03, the high end of the estimates for warm slicks) and drivetrain drag, about 0.6 m/s². It stops after 20.5 s, 27.6 s from 200 km/h; before the drivetrain drag and the engine friction at low rpm, it took 61 s from 100 km/h.

### Gearbox

`Car._update_gearbox`, automatic or manual as the driver chooses (`CarControls.automatic`). The player's gearbox starts automatic; a shift up or down while moving makes it manual, and the gearbox toggle switches between the two (see [Controls and drivers](#controls-and-drivers)). The dashboard shows AUTO or MANUAL.

Automatic, it decides as a driver would:

- **Road rpm**: decisions use `road_rpm(g)`, the engine speed that the car's road speed gives in gear g when the driven wheels grip: `|speed| / driven_radius × gear_ratio × final_drive × 60 / 2π`. They ignore the actual engine speed, which spinning wheels raise without the car going faster. Deciding on it, a flat-out start ended in fifth gear at 10 km/h. Now a spinning car stays in its gear and runs on the rev limiter until the wheels grip.
- **Up** a gear when the road rpm in the current gear exceeds `upshift_rpm` (13 800 rpm).
- **Down** a gear when the road rpm falls below `downshift_rpm` (7 500 rpm, low so the car doesn't drop to first while braking into a corner), provided the lower gear's road rpm stays below `upshift_rpm` (no shift straight back up).
- **Shift time**: a change takes `shift_time` (60 ms), during which the engine's drive is cut, as on a sequential racing gearbox; the new gear engages at the end.
- **Rev limiter**: at `redline_rpm` (14 500) the engine torque is cut, which lets spinning wheels slow down.

Flat out from a standstill, the car stays in first up to about 113 km/h, the wheels spinning less and less (138 % slip at 50 km/h, 19 % at 100 km/h).

**Manual**: the driver's shift requests (`CarControls.shift_up` / `shift_down`, read once) change gear, with the same `shift_time`. A downshift that would send the engine past `redline_rpm` at the current road speed is refused, as a real gearbox control does. Nothing shifts by itself, so the car runs on the limiter until the driver shifts up.

**Reverse**: engaged only on request, at a stop (below `stop_speed`, 0.5 m/s): a shift down from first engages reverse and a shift up from reverse engages first, in either mode. The pedals keep their roles: the throttle drives backwards, the brake brakes. Reverse used to engage by itself after the brake was held 0.4 s at a stop, with the pedals swapped: a driver braking after a spin found the brake driving the car backwards, up to 116 km/h.

### Aerodynamics

- **Downforce**: `½·ρ·v²·lift_area`, along the car's down axis, split between points over the front and rear axles by `aero_front_share`. More front share sharpens the turn-in at speed.
- **Drag**: `½·ρ·|v|²·drag_area`, opposite to the velocity, at the center of mass. With the current values the car tops out around 296 km/h in sixth.

Values shared by every car (suspension limits, gearbox automation, collision, numerics): `settings/physics.tres`, explained in [the settings guide](../game/settings/README.md#general-physics). The values of each car, with tuning tips: `settings/cars/<car>.tres`, explained in [the settings guide](../game/settings/README.md#car-setup).

## Wheelspin cues

A slide is shown and heard, so the driver knows the tyres have let go. Both nodes are children of the car scene (`car.tscn`) and read the car's state each frame. Every car gets them.

- **Engine sound** (`vehicle/engine_sound.gd`, `EngineSound`, an `AudioStreamPlayer3D` behind the driver): synthesized live through an `AudioStreamGenerator` at 22 050 Hz. The tone is the V10's firing frequency, `rpm / 60 × 5` (1 000 Hz at 12 000 rpm), with harmonics 2 to 4 (amplitudes 0.6, 0.35, 0.2) and a half-order component (0.25). The volume goes from 0.18 with the throttle closed to 0.45 fully open, and drops on overrun. The tone follows the rpm with a 1/30 s lag and the volume the throttle with a 1/12 s lag. Wheelspin sends the rpm, and the tone, to the limiter.
- **Tyre smoke** (`vehicle/tyre_effects.gd`, `TyreEffects`): one `CPUParticles3D` per wheel at its contact point, puffing while `Wheel.slip_speed` (the contact patch's sliding speed: wheelspin, lock and sideways slide together, `|(ω·r − v_x, v_y)|`) exceeds 3 m/s. The puffs are soft gray billboards (48 per wheel, 1.6 s lifetime) that rise, grow and fade, in world coordinates so they trail behind.
- **Tyre squeal** (same node): white noise through a state-variable band-pass filter (resonance 12). Its volume grows from 0 at 1.5 m/s of sliding to 0.35 at 10 m/s on the fastest sliding wheel, and its pitch from 700 to 1 100 Hz.
- **Warning lights** (race overlay): SPIN while a driven wheel's slip ratio exceeds 1.5 × `peak_slip_ratio`, LOCK while a wheel's is below the opposite.

A `--write-movie` render with a .png path also writes the sound as a .wav, which is how the sound is checked without listening. A flat-out start rose from about 250 Hz at idle to about 1 000 Hz while the wheels spun.

Their values: `settings/sounds/v10.tres` and `settings/tyre_effects.tres`, explained in [the settings guide](../game/settings/README.md#engine-sound).

## Controls and drivers

- `drivers/input_setup.gd` (`InputSetup.register()`) declares the input actions with the bindings of `settings/controls.tres` ([Controls](../game/settings/README.md#controls)), so the project file stays free of input bindings: `accelerate`, `brake`, `steer_left`, `steer_right`, `reset_car`, `switch_camera`, `toggle_telemetry`, `toggle_minimap`, `shift_up`, `shift_down`, `toggle_gearbox`. A binding names a key by its position (`key:W`, Z on AZERTY: a physical keycode) or by its printed letter (`label:M`: a keycode), a gamepad button or a gamepad axis (`button:start`, `axis:trigger_right`); an unknown one is reported at startup.
- A driver is a node that writes a car's `CarControls` every physics step.
- `PlayerDriver`: triggers and stick read as is. A key is all or nothing, so the keyboard throttle opens at 4 full travels per second (0.25 s to full, as a foot pressing the pedal) and closes at 10; keyboard steering moves towards the key's target at 3 locks/s and back to center at 5 locks/s. It reads the gearbox actions: shift up, shift down, and the toggle between automatic and manual.
- Keyboard steering range: a held key turns the front wheels to the angle of a turn taken at `key_grip` (1.5 g), plus the front tyres' peak slip angle, within the full lock: `angle = atan(wheelbase / R) + key_slip_share × atan(peak_slip_angle)`, with `R = v² / (key_grip × g)`. The wheelbase comes from the wheel positions (`Car.wheelbase()`). Beyond that angle the front tyres would only slide further past their peak; before it, at 100 km/h a key gave about 15° at once against a tyre peak near 6°. Nothing corrects the car: only the travel of the key changes. At low speed the angle reaches the full lock.
- Gamepad steering range: it narrows with speed, down to 35 % at 70 m/s, since a stick can't dose small angles at high speed like a wheel can.
- `TrackDriver`: the computer driver (`--driver=ai`), see [Computer driver](#computer-driver).
- `AutotestDriver`: see [Checks](#checks).
- The keyboard gives the brake at 0 or 100 %, and the throttle at 100 % once pressed for 0.25 s. At full throttle in first or second gear the engine pushes about twice what the rear tyres transmit, as on a real single-seater: the car is traction-limited at low speed, and full throttle out of a slow corner spins it. A gamepad trigger doses the throttle.

Their values: `settings/player_driver.tres` and `settings/controls.tres`, explained in [the settings guide](../game/settings/README.md#player-driver).

## Camera

Code: `camera/car_camera.gd` (`CarCamera`). C or Y switches views.

- **Chase**: behind and above the car (`chase_offset`, 6 m back, 1.5 m up). Only the heading is smoothed (`chase_stiffness`), so the camera keeps its distance at any speed and swings behind the car in a turn; it ignores roll and pitch so the horizon stays level.
- **Cockpit**: the eye is at the model's `Driver` node plus `eye_offset` (12.5 cm up, 6 cm forward: inside the helmet at visor height), looking forward with a `cockpit_tilt` of 3° down. The driver node is hidden in this view. Without a driver node, `cockpit_offset` gives the eye position in the car's frame.
- **Field of view**: `base_fov` (60°) plus up to `speed_fov` (12°) at `speed_fov_speed` (300 km/h), for the sense of speed.

Its values: `settings/camera.tres`, explained in [the settings guide](../game/settings/README.md#camera).

## Telemetry

`ui/telemetry.gd` (`Telemetry`, a `CanvasLayer`), toggled with F3, T or Back: speed, gear, rpm, engine torque, pedals, steering, downforce, then per wheel the load, suspension travel, spin, slip ratio, slip angle and tyre forces. `Telemetry.describe(car)` builds the same text for the autotest trace. It refreshes `telemetry_refresh_rate` times a second (10) and shares the look of the race overlay ([Overlay settings](../game/settings/README.md#overlays)).

## Scenes

- `scenes/driving_scene.gd` is shared by the driving scenes: it connects the camera and telemetry to the car, adds the driver, and, when the scene has a child named `Track`, spawns the car on it, makes resets put the car back on the nearest stretch of road (`Car.reset_provider`), and adds a lap timer and the race overlay. It registers the input actions, whoever drives. User arguments: `--autotest`, `--camera=cockpit`, `--spawn=<m>`, `--driver=ai`.
- `scenes/figure_eight.tscn` (main scene): the figure-eight circuit.
- `scenes/test_ground.tscn`: a flat 6 km grid (thin lines every meter, thick ones every 10 m, from `shaders/grid_ground.gdshader`), used by the autotest.
- `scenes/showroom.tscn`: an imported car on a plain floor, with an orbit camera; `-- --angle=<degrees>` holds a fixed view.

Its values: `settings/showroom.tres`, explained in [the settings guide](../game/settings/README.md#showroom).

### Lighting

The scenes share the configurator's lighting, calibrated by sampling pixels of both renders (they agree within 4/255):

- sun `Transform3D(0.6, −0.651, 0.465, 0, 0.581, 0.814, −0.8, −0.488, 0.349, 4, 7, 3)`, energy 0.5, shadows up to 80 m;
- ambient light color (0.58, 0.6, 0.62), energy 0.27;
- sky background (0.79, 0.83, 0.87); showroom floor albedo (0.663, 0.678, 0.702), roughness 1.

## Figure-eight circuit

Code: `track/figure_eight_track.gd` (`FigureEightTrack`), `shaders/road.gdshader`. The whole circuit is generated in `_ready` from its settings ([Circuit settings](../game/settings/README.md#figure-eight-circuit)).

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

Its values: `settings/tracks/figure_eight.tres`, explained in [the settings guide](../game/settings/README.md#figure-eight-circuit).

## Lap timing

`track/lap_timer.gd` (`LapTimer`) follows a car's distance along the lap every physics step. A lap counts when the car crosses the start line forward (the distance wraps from the end of the lap to its start) after covering `lap_min_coverage` (90 %) of the lap since the last crossing; the first crossing starts the timing, as the car spawns `spawn_distance` (8 m) behind the line. A move longer than `lap_jump` (30 m) in one step is a reset: the lap under way is still timed but marked void, and not kept as last or best.

Its values: `settings/race.tres`, explained in [the settings guide](../game/settings/README.md#race).

## Race overlay

`ui/hud.gd` (`Hud`, a `CanvasLayer`) shows the lap times in the top right corner (lap number, time of the lap under way, marked "(void)" after a reset, last and best laps), the SPIN and LOCK warning lights at the top center (see [Wheelspin cues](#wheelspin-cues)), the dashboard in the bottom left corner and the minimap in the bottom right one (`minimap_size`, 320 × 320 px).

`ui/dashboard.gd` (`Dashboard`, a `Control` that draws itself):

- a round rev counter: graduations every 500 rpm, numbered in thousands from 0 to `dash_max_rpm` (15 000) over 270°, and colored bands from the car's setup along the rim: blue for under-revving, below its `downshift_rpm` (7 500); yellow for shift soon, from `dash_shift_warning` (1 000 rpm) below its `upshift_rpm` (13 800) to its rev limiter; red from its `redline_rpm` (14 500) to the end of the scale; the needle moves towards `Car.rpm` at most at `dash_needle_rate` (30 000 rpm/s), so a gear change sweeps it as a real needle swings instead of making it jump; it is drawn from 40 % of the radius outwards to leave the center free;
- the gear in large type at the center, R in reverse, and the gearbox mode, AUTO or MANUAL, under it;
- the speed in km/h, rounded, in the gap at the bottom of the scale.

`ui/minimap.gd` (`Minimap`, a `Control` that draws itself):

- it has no background, over the scene; the road is a polyline of points every 8 m with a dark outline, which keeps it readable over the sky or the grass; the stretches higher than 1 m are drawn last, outline included, so the bridge reads as passing over the road beneath; a yellow tick marks the start line and a yellow arrow the car (its position at the arrow's centroid);
- screen x is −world x and screen y is −world z, so the car's left is the screen's left when it heads up;
- **rotating** mode (at start, `minimap_rotating`) is centered on the car with its heading up, at a fixed scale where the track's largest span (the farthest two road points, 800 m on the eight) fits the radius: wherever the car is, no part of the track leaves the map. **Fixed** mode fits the whole track, north up. M or the D-pad up switches.

Its values: `settings/hud.tres`, explained in [the settings guide](../game/settings/README.md#overlays).

## Computer driver

`drivers/track_driver.gd` (`TrackDriver`), with `--driver=ai`, laps the track; it is the starting point of the AI opponent.

- **Steering**: pure pursuit towards the centerline point `aim_base` (8 m) + `aim_time` (0.5 s) of travel ahead.
- **Speed**: probes the centerline radius every `probe_step` (10 m) up to the braking distance ahead plus `horizon_extra`. Each probe allows `√(corner_grip × radius)` (13 m/s²) at the corner, so the car may go `√(v_corner² + 2 × braking × d)` now (18 m/s²), capped at `max_speed` (85 m/s). Over the target speed it brakes in proportion to the excess.
- **Pedals**: dosed like a driver: eased off at 6 travels per second while a driven wheel spins or a wheel locks beyond a slip ratio of 0.12, pressed again at 3 per second.
- It laps in 36.1 s (38.6 s for the first lap, from a standing start).

Its values: `settings/ai_driver.tres`, explained in [the settings guide](../game/settings/README.md#computer-driver).

## Checks

### Autotest

```sh
godot --headless --path game --fixed-fps 240 res://scenes/test_ground.tscn -- --autotest
```

`AutotestDriver` drives on the flat test ground: settle, full throttle for 30 s, full braking to a stop, 3 s at rest, then a steady circle at 90 km/h with a fixed steering of 0.25 for 20 s. Like a driver, it doses the pedals: it eases off at 6 travels per second while the driven wheels spin or a wheel locks beyond a slip ratio of 0.12, and presses again at 3 per second. `--trace` prints the telemetry every second. It exits with code 1 when a check fails:

| Check | Threshold | Last result |
| --- | --- | --- |
| No NaN or infinite value | | ok |
| 0–100 km/h | under 3.5 s | 2.50 s (0–200 km/h: 5.44 s) |
| Top speed after 30 s | 290–350 km/h | 296 km/h, sixth gear |
| Braking from top speed | within 150 m | 115.3 m, 3.67 s |
| Still at rest | below 0.02 m/s | 0.00007 m/s |
| Circle at 90 km/h | above 1.2 g | 1.52 g |
| No spin in the circle | sideslip below 10° | 1.38° |

Its values: `settings/autotest.tres`, explained in [the settings guide](../game/settings/README.md#autotest).

### Renders

`--write-movie <dir>/frame.png --quit-after <frames>` records frames without a player, which is how views are checked: for example `godot --path game --fixed-fps 60 --write-movie frames/f.png --quit-after 60 -- --camera=cockpit --spawn=1080` shows the cockpit on the bridge ramp.

### Scenario scripts

One-off checks are written as SceneTree scripts outside the repository, run with `godot --headless --path game --fixed-fps 240 -s <script>`; they instantiate a scene and drive the car from `physics_frame`. Last results:

- **Guard rail**: the car thrown at the bridge rail at 5°, 15°, 30° and 60°, 150 km/h, rises at most 5 cm above the road and scrapes along (before the fixes: up to 68 m).
- **Low-speed corners**: from 40 km/h, the steering ramped to 30 % or full lock with a fixed throttle. At a third of the throttle the car holds (sideslip below 7°). At half throttle it lets go only once its speed has climbed past the grip limit of the turn. At full throttle it spins out, as a traction-limited car does.
- **Driving feel**: the real `PlayerDriver` fed with key presses (`Input.action_press`), so the keyboard ramps and steering range apply. S1: full lock then full throttle (slow corner exit). S2: full throttle in a straight line. S3: lift and hold a steering key 2 s. S4: steering key with throttle, then lift. S5: lift and hold a steering key 3 s, with the instantaneous rotation center (the point of the car with no sideways speed, `−v_lateral / yaw rate` from the center of mass; rear axle at −1.62 m, front at +1.98 m). Before the tyre plateau, the keyboard steering range and the softer rear bar, then after:

  | Scenario | Before | After |
  | --- | --- | --- |
  | S1 at 100 km/h, max sideslip | 9.4° | 10.8° |
  | S1 at 100 km/h, time spinning | 2.20 s | 0.97 s |
  | S2 from 30 / 50 km/h, time spinning | 2.07 / 0.87 s | 1.18 / 0.43 s |
  | S3 at 100 km/h, max sideslip / lateral acceleration | 0.9° / 2.14 g | 3.0° / 2.33 g |
  | S3 at 200 km/h, max sideslip | 4.9° | 4.0° |
  | S5 at 100 km/h, front / rear slip angle | 10.4° / 3.3° | 10.8° / 4.2° |
  | S5 at 100 km/h, rotation center | −0.23 m | +0.28 m |
  | S1 at 60, S4 at 120, S5 at 40 km/h | spin | spin |

  The spins left are full throttle in first or second gear with the wheels turned, or a full lock at 40 km/h: the rear is traction-limited there, as on a real single-seater. Softer engine braking (40 N·m) and a lower `slip_speed_floor` (2 m/s) changed none of them, and a slower keyboard throttle (1.5 travels per second) helped one case and hurt another. At speed the rotation center sits near the center of mass, which is the physics of a car cornering on its grip: the rear tyres slip a few degrees too.
- **Laps**: a pure-pursuit driver (`TrackDriver` before its pedal dosing) laps without leaving the road (at most 2.7 m from the centerline), vertical speed at most 3.2 m/s on the ramps, all four wheels loaded throughout.
