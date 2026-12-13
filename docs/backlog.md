# Backlog

Ideas and requests set aside for later. Each entry says what is wanted and, when known, how it could be built.

## Cockpit

- **Steering wheel that follows the controls.** A wheel in the cockpit turns with the steering input (a lock-to-lock ratio to choose, about 2× the road-wheel angle reads well). The configurator would model it as its own part (`part=steering_wheel` in the extras) so Godot can rotate it around its column axis.
- **Driver's hands on the wheel.** Hands (gloves) attached to the wheel rim at about 9 and 3 o'clock, turning with it. Later: let go with one hand on gear changes.

## Collision

- **One collision shape per part.** Replace the car's single body box and wheel boxes with one convex hull per part of the .glb, computed at import (about 50 hulls). A breaking part then takes its hull away. The tyres keep a raised shape that never touches the ground, so it does not fight the suspension rays.

## Driving aids

To build once the base physics model is right: the car must first drive well without them.

Arcade aids, each one switchable on or off (from a menu, and from a key or button while driving):

- **Traction control**: cuts the throttle when a driven wheel spins beyond a slip ratio threshold (the autotest driver already does a crude version: throttle 0.6 above 0.12 slip).
- **ABS**: releases the brake on a wheel that is about to lock.
- **Stability control**: trims throttle and brakes single wheels when the yaw rate departs from the one the steering asks for.
- **Steering assist**: limits the steering angle to the one that gives peak lateral grip.

Each aid needs visual feedback when it acts: an indicator on the HUD that lights up while it intervenes (TC, ABS, ESC), and the list of the aids that are on.

## Racing

- **AI opponent**: a second car on the circuit, driven by `TrackDriver` (which already laps the track along its centerline, see [implementation.md](implementation.md#computer-driver)); then a racing line instead of the centerline, and avoiding the other car.
- **Drivers of different skill**: a second computer driver file (`settings/ai_driver.tres` copied, with a lower `corner_grip`, a shorter `braking` or a slower pedal dosing) to check that a team can deviate from the optimal values.

## Settings

- **Road and ground looks**: settings for the road markings (edge lines, start line) and the ground grid, which are still the defaults of the uniforms in `shaders/road.gdshader` and `shaders/grid_ground.gdshader`.
