# Implementation notes

How the game is built, system by system: what each part computes, the conventions it relies on, the parameters that tune it and how to check a change. Keep this file in step with the code: a change to a system updates its section.

Deferred features are listed in [backlog.md](backlog.md).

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
- The collision shape (`car.tscn`) is a single box, 0.8 × 0.5 × 4.4 m, centered 0.4 m up. The wheels have no collision shape: they touch the ground only through their rays.
- `can_sleep` is off so the car never freezes.

### Suspension

One ray per wheel, cast along the car's down axis from an anchor `ANCHOR_HEIGHT` (0.25 m) above the wheel center, over `ANCHOR_HEIGHT + droop + radius`.

- **Compression** is measured from the static position: `static_compression + ANCHOR_HEIGHT − (hit distance − radius)`. The static compression is the one that holds the static load: `static_load / spring_rate`, with the static load split by `front_weight` between the axles.
- **Spring and damper**: `load = k·compression + c·(compression rate)`. The damper rate is derived from the damping ratio: `c = 2·ζ·√(k·m_corner)`, with `m_corner` the static load over g. Raise `damping_ratio` for a car that settles faster and bounces less, lower it for more grip on bumps.
- **Bump stop**: beyond `BUMP_TRAVEL` (5 cm) of compression past static, the stiffness rises by `BUMP_STIFFNESS × k` (10 times), so the car never bottoms out through the ground.
- **Droop**: without contact, the wheel hangs `droop` below its static position.
- **Anti-roll bars**: on each axle, `rate × (compression_left − compression_right)` of load moves from the less compressed wheel to the more compressed one. A stiffer front bar gives more understeer, a stiffer rear bar more oversteer.
- Loads are clamped at 0: a tyre cannot pull the car down.
- **Visuals**: the upright moves by the travel (clamped between −droop and the bump stop) and turns by the steering angle.

### Tyres

`TyreModel.force(slip_ratio, slip_tan, load, setup)` returns the force in the contact patch: x along the wheel's heading (positive pushes forward), y sideways (positive to the wheel's left, opposing a slide to the right).

- **Slips**: `slip_ratio = (ω·r − v_x) / ref` and `slip_tan = v_y / ref`, with `ref = max(|v_x|, slip_speed_floor)`. The floor (5 m/s) keeps the slips finite at a standstill; below it the tyre behaves like a viscous damper, which holds the car still.
- **Combined slip** (similarity method): both slips are normalized by their peaks (`peak_slip_ratio`, `peak_slip_angle`), then combined into one magnitude `s = √(sx² + sy²)`. A single curve gives the force magnitude, shared between both directions by the ratio of the normalized slips: a tyre braking hard has less left for cornering.
- **Curve**: `sin(C·atan(B·s))` with `B = tan(π / 2C)`, so it peaks at 1 for `s = 1`, then drops slowly. `tyre_shape` is C: a higher value drops faster after the peak (a more abrupt slide).
- **Peak force**: `μ·load`, where `μ = grip × (1 − load_sensitivity × (load / nominal_load − 1))`, floored at half the grip. Load sensitivity makes a loaded tyre less efficient, which is what makes weight transfer matter (and anti-roll bars work).
- **Contact frame**: the heading is projected on the ground plane given by the ray's hit normal; the lateral axis is `normal × forward`. The velocity of the contact point includes the body's rotation (`v + ω × (p − center_of_mass)`).
- The force applied at the contact point is `forward·Fx + lateral·Fy + up·load`.

### Wheel spin and drivetrain

- **Engine**: `torque_curve` (points of rpm and N·m, linearly interpolated by `CarSetup.torque_at`, flat beyond the ends) times the throttle. Above `redline_rpm` the torque is cut; with the throttle released above idle + 500 rpm, `engine_brake` N·m holds the car back.
- **rpm** follows the driven wheels: `|average driven spin × total ratio| × 60 / 2π`, floored at `idle_rpm`. There is no clutch: the engine is always coupled.
- **Torque to the wheels**: `engine_torque × gear_ratio × final_drive × efficiency`, split evenly between driven wheels (open differential without slip transfer).
- **Inertia**: each driven wheel adds its share of the engine inertia seen through the gearbox, `engine_inertia × ratio² / driven_count`. Low gears therefore accelerate the wheels more slowly.
- **Spin integration** is implicit: the tyre force reacts so strongly to spin that an explicit step oscillates. The tyre force's slope with respect to spin is measured numerically (a nudge of `SPIN_EPSILON` = 0.05 rad/s) and added to the inertia for the step: `ω += dt·(T − Fx·r) / (I + dt·stiffness)`.
- **Brakes and rolling resistance** act as a torque that slows the spin towards 0 without reversing it (`_apply_brake`): `brake × brake_torque + rolling_resistance × load × radius`. Rolling resistance is what keeps a car at rest still on a slope and slows a coasting car.

### Gearbox

Automatic: up a gear above `upshift_rpm`, down below `downshift_rpm` (set low, 7 500 rpm, so the car doesn't drop to first while braking into a corner).

**Reverse**: at a stop (below 0.5 m/s), holding the brake (> 0.5) without throttle for 0.4 s engages reverse. In reverse the pedals swap: brake drives, throttle brakes. Throttle at a stop goes back to first.

### Aerodynamics

- **Downforce**: `½·ρ·v²·lift_area`, along the car's down axis, split between points over the front and rear axles by `aero_front_share`. More front share sharpens the turn-in at speed.
- **Drag**: `½·ρ·|v|²·drag_area`, opposite to the velocity, at the center of mass. With the current values the car tops out around 305 km/h in sixth.

### Tuning values

Current values of `CarSetup` (prototype 01):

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
| | `load_sensitivity` | 0.08 | Loss of μ per nominal load of extra load |
| | `nominal_load` | 3 000 N | |
| | `peak_slip_ratio` | 0.10 | Longitudinal slip of peak force |
| | `peak_slip_angle` | 0.10 (tan) | About 5.7° |
| | `tyre_shape` | 1.5 | Drop after the peak |
| | `rolling_resistance` | 0.015 | |
| | `slip_speed_floor` | 5 m/s | |
| Steering | `max_steer_angle` | 20° | |
| Engine | `torque_curve` | 250 N·m at 4 000 rpm, 330 at 8 000, 370 at 11 000, 360 at 13 000, 320 at 14 500 | |
| | `idle_rpm` / `redline_rpm` | 4 000 / 14 500 | |
| | `engine_brake` | 50 N·m | |
| | `engine_inertia` | 0.15 kg·m² | |
| Gearbox | `gear_ratios` | 2.93, 2.2, 1.75, 1.45, 1.22, 1.05 | |
| | `reverse_ratio` | 3.0 | |
| | `final_drive` | 5.4 | |
| | `efficiency` | 0.9 | |
| | `upshift_rpm` / `downshift_rpm` | 13 800 / 7 500 | |
| Wheels | `wheel_inertia_front` / `rear` | 0.9 / 1.2 kg·m² | |
| Brakes | `brake_torque_front` / `rear` | 2 600 / 1 900 N·m | Balance 58 % front |
| Aero | `lift_area` | 3.0 m² | Downforce coefficient × area |
| | `drag_area` | 1.1 m² | Drag coefficient × area |
| | `aero_front_share` | 0.45 | |
| | `air_density` | 1.225 kg/m³ | |

Tuning tips:

- **Too much understeer**: lower the front anti-roll bar, raise the rear one, move `aero_front_share` forward, or raise `front_weight`.
- **Snap oversteer**: lower `tyre_shape` (gentler drop after the peak) or raise `peak_slip_angle` (a wider peak).
- **Wheelspin out of slow corners**: lower the first gear ratios or the low-rpm torque.
- **Brakes lock**: lower the brake torques, or move the balance towards the axle that doesn't lock.
- **Car bounces**: raise `damping_ratio`. **Car bottoms out**: raise the springs.

## Controls and drivers

- `drivers/input_setup.gd` (`InputSetup.register()`) declares the input actions in code, so the project file stays free of input bindings: `accelerate`, `brake`, `steer_left`, `steer_right`, `reset_car`, `switch_camera`, `toggle_telemetry` (keys and buttons in the README).
- A driver is a node that writes a car's `CarControls` every physics step.
- `PlayerDriver`: triggers and stick read as is; keyboard steering moves towards the key's target at 3 locks/s and back to center at 5 locks/s. The steering range narrows with speed, down to 35 % at 70 m/s, since a key or a stick can't dose small angles at high speed like a wheel can.
- `AutotestDriver`: see [Checks](#checks).

## Camera

Code: `camera/car_camera.gd` (`CarCamera`). C or Y switches views.

- **Chase**: behind and above the car (`chase_offset`, 6 m back, 1.5 m up). Only the heading is smoothed (`chase_stiffness`), so the camera keeps its distance at any speed and swings behind the car in a turn; it ignores roll and pitch so the horizon stays level.
- **Cockpit**: the eye is at the model's `Driver` node plus `eye_offset` (12.5 cm up, 6 cm forward: inside the helmet at visor height), looking forward with a `cockpit_tilt` of 3° down. The driver node is hidden in this view. Without a driver node, `cockpit_offset` gives the eye position in the car's frame.
- **Field of view**: `base_fov` (60°) plus up to `speed_fov` (12°) at 300 km/h, for the sense of speed.

## Telemetry

`ui/telemetry.gd` (`Telemetry`, a `CanvasLayer`), toggled with F3, T or Back: speed, gear, rpm, engine torque, pedals, steering, downforce, then per wheel the load, suspension travel, spin, slip ratio, slip angle and tyre forces. `Telemetry.describe(car)` builds the same text for the autotest trace. It refreshes 10 times a second.

## Scenes

- `scenes/driving_scene.gd` is shared by the driving scenes: it connects the camera and telemetry to the car, adds the driver, and, when the scene has a child named `Track`, spawns the car on it and makes resets put the car back on the nearest stretch of road (`Car.reset_provider`). User arguments: `--autotest`, `--camera=cockpit`, `--spawn=<m>`.
- `scenes/figure_eight.tscn` (main scene): the figure-eight circuit.
- `scenes/test_ground.tscn`: a flat 6 km grid (thin lines every meter, thick ones every 10 m, from `shaders/grid_ground.gdshader`), used by the autotest.
- `scenes/showroom.tscn`: an imported car on a plain floor, with an orbit camera.

### Lighting

The scenes share the configurator's lighting, calibrated by sampling pixels of both renders (they agree within 4/255):

- sun `Transform3D(0.6, −0.651, 0.465, 0, 0.581, 0.814, −0.8, −0.488, 0.349, 4, 7, 3)`, energy 0.5, shadows up to 80 m;
- ambient light color (0.58, 0.6, 0.62), energy 0.27;
- sky background (0.79, 0.83, 0.87); showroom floor albedo (0.663, 0.678, 0.702), roughness 1.

## Figure-eight circuit

Code: `track/figure_eight_track.gd` (`FigureEightTrack`), `shaders/road.gdshader`. The whole circuit is generated in `_ready`; all its settings are exported variables.

- **Centerline**: a lemniscate of Gerono, `x = a·cos t, z = b·sin 2t`, with `a` = `half_length` (400 m) and `b` = `half_width` (100 m). The ends have a radius of `4b²/a` (100 m); the straights cross at the origin at `2·atan(2b/a)` (53°). The lap is 1 902 m.
- **Sampling**: the curve is sampled finely (8 192 points from `start_t`), measured, then resampled every `sample_step` (about 2 m, adjusted to divide the lap). Distances along the lap (`s`) start at 0 on the start line, at `t = 3π/2 − 0.4`, on the straight that passes under the bridge.
- **Bridge**: the road height is a bell curve of `s`, `bridge_height · exp(−½·(d / bridge_spread)²)`, where `d` is the distance along the lap to the crossing at `t = π/2` (`bridge_s`, 1 122 m). With 7 m and a spread of 100 m, the steepest slope is 4.2 % and the clearance under the deck 6.4 m. The ramps are long, so the crest is gentle: at 80 m/s its curvature costs about 4.5 m/s² of load, well below gravity plus downforce.
- **Road deck**: one mesh with three surfaces: the top (road shader), the sides and underside (concrete, `deck_thickness` 0.6 m), and the guard rails. The deck is `road_width` (12 m) plus a `shoulder_width` (1 m) on each side. The collision shape is a trimesh of the same triangles, with backface collision on.
- **Guard rails**: thin walls, 0.9 m high and 0.2 m thick, on both edges wherever the road is higher than `rail_min_height` (0.25 m).
- **Pillars**: cylinders of 0.6 m radius every `pillar_spacing` (30 m) where the road is higher than 1.5 m, skipped within 9 m (half the deck plus 2 m) of the road passing underneath. They have collision.
- **Ground**: a grass field (the grid shader in greens) 600 m larger than the eight, 2 cm below the road.
- **Triangle winding**: Godot's front faces are clockwise. `_triangle` orders each triangle from the normals it is given, so geometry code only has to provide the right normals.
- **Road shader**: UV.x is the lateral offset from the centerline in meters, UV.y the distance along the lap. It paints asphalt, white edge lines (0.25 m) inside the road edges, the concrete shoulder, and a checkered start line (0.5 m squares over 1.5 m).
- **API**: `point_at(s)`, `tangent_at(s)`, `spawn_transform(s)` (on the centerline, facing the direction of travel), `nearest_s(position)` and `spawn_near(position)` (a linear search over the samples, used for resets only).

## Checks

### Autotest

```sh
godot --headless --path game --fixed-fps 240 res://scenes/test_ground.tscn -- --autotest
```

`AutotestDriver` drives on the flat test ground: settle, full throttle for 30 s (lifting to 0.6 when the driven wheels slip beyond 0.12, as a driver would), full braking to a stop, 3 s at rest, then a steady circle at 90 km/h with a fixed steering of 0.25 for 20 s. `--trace` prints the telemetry every second. It exits with code 1 when a check fails:

| Check | Threshold | Last result |
| --- | --- | --- |
| No NaN or infinite value | | ok |
| 0–100 km/h | under 3.5 s | 2.55 s (0–200 km/h: 5.24 s) |
| Top speed after 30 s | 290–350 km/h | 305 km/h, sixth gear |
| Braking from top speed | within 150 m | 125.7 m, 3.85 s |
| Still at rest | below 0.02 m/s | 0.00007 m/s |
| Circle at 90 km/h | above 1.2 g | 1.51 g |
| No spin in the circle | sideslip below 10° | 0.22° |

### Renders

`--write-movie <dir>/frame.png --quit-after <frames>` records frames without a player, which is how views are checked: for example `godot --path game --fixed-fps 60 --write-movie frames/f.png --quit-after 60 -- --camera=cockpit --spawn=1080` shows the cockpit on the bridge ramp.

### Scripted laps

A pure-pursuit driver (steering towards a point 8 m + 0.5 s ahead on the centerline, target speed from the curvature ahead) ran two laps of the eight: 42.1 s from a standing start, then 37.2 s, top speed 276 km/h, at most 2.5 m from the centerline, vertical speed at most 3.2 m/s on the ramps, and all four wheels loaded throughout (at least 940 N). That driver was a one-off check, kept out of the repository; it is the natural starting point of the AI opponent.
