# Settings

The game's tuning values, one data file per subject. This guide explains each value; keep it in step with the files. How the systems use them is in [the implementation notes](../../docs/implementation.md).

## How these files work

- A `.tres` file is a Godot resource in text form: a header naming its script, then one `name = value` line per setting. It can be edited in any text editor or in Godot's inspector.
- The script named in the header declares the settings, with their meaning and unit in its comments, and **neutral defaults** (0, empty, black): Godot's editor leaves out of a `.tres` every value equal to its script default when it saves the file, so a file that differs from the defaults keeps all its values. The editor also drops comments from a `.tres`, which is why the explanations live here.
- Each node loads its file through an exported `settings` variable (`setup` for a car, `race` for the driving scene), preloaded by default. To make a variant, copy a file and point a node at the copy: a car of another team, a weaker computer driver, another engine sound.
- Values are in SI units (m, kg, s, N) unless the table says otherwise; angles that a person tunes are in degrees, speeds that a driver reads in km/h.

| File | Script | Content |
| --- | --- | --- |
| `cars/<car>.tres` | `vehicle/car_setup.gd` (`CarSetup`) | One per car, for the teams: mass, suspension, tyres, engine, gearbox, brakes, aero ([Car setup](#car-setup)) |
| `physics.tres` | `vehicle/physics_settings.gd` (`PhysicsSettings`) | Shared by every car: suspension limits, gearbox automation, numerics ([General physics](#general-physics)) |
| `sounds/v10.tres` | `vehicle/engine_sound_settings.gd` (`EngineSoundSettings`) | Character of an engine sound, one file per engine type ([Engine sound](#engine-sound)) |
| `tyre_effects.tres` | `vehicle/tyre_effects_settings.gd` (`TyreEffectsSettings`) | Tyre smoke and squeal ([Tyre effects](#tyre-effects)) |
| `controls.tres` | `drivers/controls_settings.gd` (`ControlsSettings`) | Keys and gamepad buttons of each action ([Controls](#controls)) |
| `player_driver.tres` | `drivers/player_driver_settings.gd` (`PlayerDriverSettings`) | Keyboard and gamepad steering ([Player driver](#player-driver)) |
| `ai_driver.tres` | `drivers/track_driver_settings.gd` (`TrackDriverSettings`) | Skill of the computer driver ([Computer driver](#computer-driver)) |
| `camera.tres` | `camera/camera_settings.gd` (`CameraSettings`) | Chase and cockpit views, field of view ([Camera](#camera)) |
| `hud.tres` | `ui/hud_settings.gd` (`HudSettings`) | Race overlay, dashboard, minimap and telemetry ([Overlays](#overlays)) |
| `race.tres` | `track/race_settings.gd` (`RaceSettings`) | Start position and lap counting ([Race](#race)) |
| `tracks/figure_eight.tres` | `track/figure_eight_settings.gd` (`FigureEightSettings`) | Shape and look of the figure-eight circuit ([Figure-eight circuit](#figure-eight-circuit)) |
| `showroom.tres` | `scenes/showroom_settings.gd` (`ShowroomSettings`) | Showroom camera orbit ([Showroom](#showroom)) |
| `autotest.tres` | `drivers/autotest_settings.gd` (`AutotestSettings`) | Autotest phases and check thresholds ([Autotest](#autotest)) |

## Car setup

Values of `settings/cars/prototype-01.tres` (`CarSetup`, prototype 01); keep this table in step with the file:

| Group | Parameter | Value | Effect |
| --- | --- | --- | --- |
| Body | `mass` | 600 kg | |
| | `front_weight` | 0.45 | Share of the weight on the front axle |
| | `cg_height` | 0.28 m | Higher: more weight transfer, more roll |
| | `inertia` | (1000, 1100, 180) kg·m² | Pitch, yaw, roll |
| Springs | `spring_rate_front` / `rear` | 150 000 / 170 000 N/m | Stiffer: less travel, quicker response |
| | `damping_ratio` | 0.45 | Fraction of critical damping |
| | `anti_roll_front` / `rear` | 40 000 / 15 000 N/m | Balance between understeer and oversteer; a softer rear bar keeps the inner rear tyre loaded, so the rear holds on a lift or a turn-in |
| | `droop` | 0.05 m | Hanging travel without contact |
| Tyres | `grip` | 1.7 | Friction coefficient at nominal load |
| | `load_sensitivity` | 0.1 | Loss of μ per nominal load of extra load |
| | `nominal_load` | 3 000 N | At `reference_width` |
| | `reference_width` | 0.3 m | Nominal load scales with the tyre width |
| | `peak_slip_ratio` | 0.12 | Longitudinal slip of peak force |
| | `peak_slip_angle` | 0.14 (tan) | About 8°, usual for a racing slick: a wide peak leaves a margin between grip and slide |
| | `tyre_shape_longitudinal` | 1.1 | Drop after the peak: 99 % left spinning or locked, close to the flat plateau measured on slicks. Kept above 1.01 |
| | `tyre_shape_lateral` | 1.08 | 99 % left in a full slide |
| | `rolling_resistance` | 0.03 | Share of the load that resists rolling |
| | `slip_speed_floor` | 5 m/s | |
| Steering | `max_steer_angle` | 20° | |
| Engine | `torque_curve` | 110 N·m at 3 000 rpm, 220 at 6 000, 320 at 9 000, 370 at 11 500, 355 at 13 500, 320 at 14 500 | |
| | `idle_rpm` / `redline_rpm` | 3 000 / 14 500 | |
| | `launch_rpm` | 8 000 | Engine speed held by the slipping clutch at full throttle |
| | `engine_brake_idle` / `engine_brake` | 30 / 80 N·m | Engine braking with the throttle closed, at idle / at the rev limiter (linear in between) |
| | `engine_inertia` | 0.15 kg·m² | |
| Gearbox | `gear_ratios` | 3.4, 2.2, 1.75, 1.45, 1.22, 1.05 | First gear tops out near 100 km/h, as on a racing single-seater |
| | `reverse_ratio` | 3.0 | |
| | `final_drive` | 5.4 | |
| | `efficiency` | 0.9 | |
| | `drivetrain_drag` | 30 N·m | Gearbox and differential drag at each driven wheel; slows a coasting car once the clutch is open |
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

## General physics

Shared by every car: `vehicle/physics_settings.gd` (`PhysicsSettings`, a `Resource`) declares them, `settings/physics.tres` holds their values, and `Car.physics` loads that file. This table is the reference for what each one does; keep it in step with the file.

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Suspension | `anchor_height` | 0.25 m | Height of the ray's start above the wheel center, inside the body. The ray reaches `anchor_height + droop + radius` down. |
| | `bump_travel` | 0.05 m | Upward travel from static ride height before the bump stop. |
| | `bump_stiffness` | 10 | Bump stop stiffness, as a multiple of the spring rate: the car never bottoms out through the ground. |
| | `max_travel` | 0.08 m | Largest upward travel, bump stop included. A ray that finds the ground higher (a wheel over a kerb or a rail) is clamped there; anything higher is for the collision shapes. Must stay below `wheel_box_clearance`. |
| | `max_damper_speed` | 2 m/s | Damper speed limit. A real damper saturates, and a ray jumping onto an obstacle would otherwise read as an enormous speed in a single step. |
| Gearbox | `stop_speed` | 0.5 m/s | Below it the car counts as stopped, for engaging reverse or first gear. |
| Collision | `wheel_box_clearance` | 0.15 m | Gap between the bottom of a wheel and its collision box, so the boxes never touch flat ground. |
| Numerics | `spin_epsilon` | 0.05 rad/s | Nudge used to measure how fast the tyre force changes with wheel spin, for the implicit spin integration. |

Before `max_travel`, `max_damper_speed` and the wheel boxes, grazing the bridge rail at 150 km/h sent the car up to 68 m.

## Engine sound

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

## Tyre effects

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

## Controls

`settings/controls.tres` (`ControlsSettings`, declared in `drivers/controls_settings.gd`), read by `InputSetup.register()`. Each action lists its bindings, each a string `"<kind>:<name>"`:

- `key:<name>`: a keyboard key by its position, named after the QWERTY key at that position as Godot names keys (`W`, `Up`, `F3`, `Space`, `Backspace`…): `key:W` is the key under 2 whatever the layout, Z on an AZERTY keyboard, so `key:W`, `key:A`, `key:S`, `key:D` give ZQSD on AZERTY. Suited to the driving keys, whose layout matters;
- `label:<name>`: a keyboard key by the letter printed on it, wherever the layout puts it: `label:M` is the M key on QWERTY and AZERTY alike. Suited to keys chosen for their initial (Camera, Telemetry, Gearbox, Map);
- `button:<name>`: a gamepad button, `a`, `b`, `x`, `y` (bottom, right, left and top face buttons), `back`, `guide`, `start`, `left_stick`, `right_stick`, `left_shoulder`, `right_shoulder`, `dpad_up`, `dpad_down`, `dpad_left`, `dpad_right`;
- `axis:<name>`: a gamepad axis pushed one way, `trigger_left`, `trigger_right`, `left_left`, `left_right`, `left_up`, `left_down`, and the same for `right_…`.

An unknown binding is reported as an error at startup and skipped. The gamepad's left stick steers directly (see [Player driver](#player-driver)), outside these bindings. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Driving | `accelerate` | `key:Up`, `key:W`, `axis:trigger_right` | Throttle. |
|  | `brake` | `key:Down`, `key:S`, `axis:trigger_left` | Brake. |
|  | `steer_left` | `key:Left`, `key:A` | Steer left. |
|  | `steer_right` | `key:Right`, `key:D` | Steer right. |
|  | `reset_car` | `key:Backspace`, `button:start` | Put the car back on the road. |
| Gearbox | `shift_up` | `key:R`, `key:U`, `key:PageUp`, `button:right_shoulder` | Shift up; from reverse at a stop, engage first. |
|  | `shift_down` | `key:F`, `key:J`, `key:PageDown`, `button:left_shoulder` | Shift down; from first at a stop, engage reverse. |
|  | `toggle_gearbox` | `label:G`, `button:dpad_down` | Switch the gearbox between automatic and manual. |
| Views | `switch_camera` | `label:C`, `button:y` | Switch between the chase and cockpit views. |
|  | `toggle_telemetry` | `key:F3`, `label:T`, `button:back` | Show or hide the telemetry. |
|  | `toggle_minimap` | `label:M`, `button:dpad_up` | Switch the minimap between rotating and fixed. |
| Response | `deadzone` | 0.1 | Share of a trigger or stick travel below which an action is not pressed (0 to 1). |

## Player driver

`settings/player_driver.tres` (`PlayerDriverSettings`, declared in `drivers/player_driver_settings.gd`), loaded by `PlayerDriver.settings`. Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Keyboard throttle | `key_throttle_rate` | 4 full travel per second | Speed of the keyboard throttle towards full: a key is all or nothing, and a foot takes a moment to press the pedal down. |
|  | `key_throttle_release_rate` | 10 full travel per second | Speed of the keyboard throttle back to closed. |
| Keyboard steering | `key_steer_rate` | 3 full locks per second | Speed of the keyboard steering towards the key's lock. |
|  | `key_return_rate` | 5 full locks per second | Speed of the keyboard steering back to center. |
| Keyboard steering range | `key_grip` | 1.5 g | Lateral acceleration of the turn a held steering key aims for; the autotest circle holds 1.5 g at 90 km/h. Lower: smaller angles at speed. |
|  | `key_slip_share` | 1.0 | Share of the front tyres' peak slip angle (`peak_slip_angle` of the car) added to the geometric angle of that turn: at 1 a held key brings the front tyres to their peak grip. |
| Gamepad | `pad_deadzone` | 0.08 | Stick or trigger travel below which the gamepad is ignored, and the keyboard used (0 to 1). |
| Gamepad steering range | `steer_range_speed` | 70 m/s | Speed at which the stick's steering range reaches its minimum. |
|  | `steer_range_min` | 0.35 | Share of the steering range kept at steer_range_speed: a stick cannot dose small angles at speed like a wheel can. |

## Computer driver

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

## Camera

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

## Overlays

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
| Minimap | `minimap_size` | (320, 320) px | Size of the minimap (in rotating mode, the car is at the center and the track fits in a circle of the smaller side). |
|  | `minimap_rotating` | true | Mode at start: rotating (centered on the car, heading up) instead of fixed (north up). |
|  | `minimap_fit_margin` | 12 px | Margin around the whole track. |
|  | `minimap_raised_height` | 1 m | Road height above which a stretch is drawn as raised (over the road beneath). |
|  | `minimap_point_step` | 8 m | Distance between the points of the drawn road. |
|  | `minimap_road_width` | 4 px | Width of the drawn road. |
|  | `minimap_outline_width` | 2 px | Width of the outline on each side of the road: it keeps the road readable over any background, and sets the raised stretches off the road beneath. |
|  | `minimap_road_color` | (0.78, 0.8, 0.82, 1) | Color of the road. |
|  | `minimap_outline_color` | (0.05, 0.06, 0.07, 0.85) | Color of the road outline. |
|  | `minimap_car_color` | (0.95, 0.76, 0.19, 1) | Color of the car marker and of the start line. |
|  | `minimap_car_length` | 15 px | Length of the car marker. |
|  | `minimap_car_width` | 12 px | Width of the car marker. |
|  | `minimap_start_length` | 14 px | Length of the start line tick. |
|  | `minimap_start_width` | 2 px | Width of the start line tick. |
| Dashboard | `dash_radius` | 120 px | Radius of the rev counter dial. |
|  | `dash_min_angle` / `dash_max_angle` | −135 / 135 degrees | Needle angle at 0 rpm and at `dash_max_rpm`, clockwise from straight up. |
|  | `dash_max_rpm` | 15 000 rpm | Top of the rev counter scale. |
|  | `dash_major_step` | 1 000 rpm | Numbered graduation step (the numbers are in thousands of rpm). |
|  | `dash_minor_divisions` | 2 | Intervals between two numbered graduations (2: one small tick in between). |
|  | `dash_face_color` | (0.05, 0.06, 0.07, 0.6) | Color of the dial face. |
|  | `dash_scale_color` | (0.9, 0.93, 0.95, 1) | Color of the dial rim, graduations and numbers. |
|  | `dash_rim_width` | 2 px | Width of the dial rim. |
|  | `dash_major_tick_length` / `dash_major_tick_width` | 12 / 2.5 px | Length and width of the numbered graduations. |
|  | `dash_minor_tick_length` / `dash_minor_tick_width` | 6 / 1.5 px | Length and width of the small graduations. |
|  | `dash_band_width` | 6 px | Width of the colored bands along the rim. |
|  | `dash_underrev_color` | (0.25, 0.55, 0.95, 0.85) | Under-revving band, from 0 to the car's `downshift_rpm`. |
|  | `dash_shift_color` | (1, 0.8, 0.1, 0.9) | Shift-soon band, from `dash_shift_warning` below the car's `upshift_rpm` to its rev limiter. |
|  | `dash_shift_warning` | 1 000 rpm | How far below the car's `upshift_rpm` the shift-soon band starts. |
|  | `dash_redline_color` | (0.9, 0.15, 0.12, 0.9) | Band from the car's rev limiter (`redline_rpm` of its setup) to the top of the scale. |
|  | `dash_label_inset` | 26 px | Distance from the rim to the center of the numbers. |
|  | `dash_label_font_size` | 14 px | Text size of the numbers and of the "×1000 rpm" caption. |
|  | `dash_caption_offset` | 0.42 | Height of the caption above the center, as a share of the radius. |
|  | `dash_needle_color` / `dash_needle_width` | (1, 0.25, 0.2, 1) / 3 px | Color and width of the needle. |
|  | `dash_needle_rate` | 30 000 rpm per second | Fastest swing of the needle: a gear change sweeps it (a 4 000 rpm drop in about 0.13 s) instead of making it jump. |
|  | `dash_needle_inner` / `dash_needle_outer` | 0.4 / 0.93 | Where the needle starts and ends, as shares of the radius from the center: it leaves the center free for the gear. |
|  | `dash_gear_font_size` | 56 px | Text size of the gear. |
|  | `dash_speed_font_size` / `dash_unit_font_size` | 34 / 14 px | Text size of the speed and of its unit. |
|  | `dash_mode_offset` | 0.34 | Height of the gearbox mode (AUTO or MANUAL) below the center, as a share of the radius. |
|  | `dash_speed_offset` | 0.62 | Height of the speed below the center, as a share of the radius. |
|  | `dash_unit_gap` | 22 px | Distance from the speed down to its unit. |
|  | `dash_font_weight` | 700 | Weight of the gear and speed text (400 regular, 700 bold). |
| Telemetry | `telemetry_font_size` | 13 px | Text size of the telemetry. |
|  | `telemetry_refresh_rate` | 10 updates per second | Refresh rate of the telemetry text. |

## Race

`settings/race.tres` (`RaceSettings`, declared in `track/race_settings.gd`), loaded by the driving scene (`race`), which hands it to the lap timer (`LapTimer.settings`). Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Start | `spawn_distance` | -8 m | Distance along the lap where the car starts, negative behind the start line. |
| Lap timing | `lap_min_coverage` | 0.9 | Share of the lap the car must cover between two crossings of the line for a lap to count. |
|  | `lap_jump` | 30 m | A move along the track longer than this in one step is a reset, which voids the lap. |

## Figure-eight circuit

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

## Showroom

`settings/showroom.tres` (`ShowroomSettings`, declared in `scenes/showroom_settings.gd`), loaded by the showroom script (`settings`). Keep this table in step with the file:

| Group | Parameter | Value | Role |
| --- | --- | --- | --- |
| Orbit | `orbit_speed` | 0.25 rad/s | Turning speed of the camera around the car. |
|  | `orbit_distance` | 8 m | Horizontal distance from the camera to the car. |
|  | `orbit_height` | 2.6 m | Height of the camera. |
|  | `start_angle` | 0.8 rad | Angle of the camera at start. |
|  | `look_height` | 0.35 m | Height of the point the camera looks at. |

## Autotest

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
