# Grand Prix

Original single-seater racing game, developed solo.

A driver's career in an alternate-reality F1: a championship where teams follow very different technical paths, inspired by what once existed (six wheels, turbo, ground effect…). The tone is serious and the priority is believable car physics (weight transfer, drivetrain, tyres), with an arcade mode and a simulation mode in the same game, and local and online multiplayer.

**Inspirations, in spirit only:** Super Monaco GP, Formula One Grand Prix (1991), Virtua Racing and Horizon Chase Turbo. No name, track, visual or sound is taken from them.

## Documents

- [Game design document](docs/game-design.md) (v0.1). The original French version, with two extra diagrams, is a [Claude Doc](https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8).
- [Implementation notes](docs/implementation.md): how each system works, its conventions and tuning values.
- [Backlog](docs/backlog.md): features set aside for later.
- [Exploration summary](docs/exploration-summary.md), in French: decisions, open questions and next steps from the exploration phase.

## Layout

```
.
├── docs/
│   ├── game-design.md      Game design document
│   ├── implementation.md   Implementation notes
│   ├── backlog.md          Deferred features
│   └── exploration-summary.md
├── game/                   Godot 4 project (GDScript, Compatibility renderer)
│   ├── assets/cars/        Cars exported by the configurator (.glb)
│   ├── vehicle/            Car physics (suspension, tyres, drivetrain, aero)
│   ├── drivers/            Player and autotest drivers
│   ├── track/              Figure-eight test circuit generator
│   ├── camera/, ui/        Car camera, telemetry overlay
│   ├── shaders/            Ground grid, road surface
│   └── scenes/             Figure-eight circuit (main scene), flat test ground, showroom
└── tools/
    └── car-configurator/   3D single-seater configurator (Vue 3 + Vite + TypeScript + Three.js)
```

## Game

Engine: **Godot 4.8 with GDScript**, the only Godot language that keeps the browser export. The car physics is custom (Godot's physics engine, Jolt, only integrates the body and handles collisions), at a fixed 240 Hz step. Open `game/project.godot` in Godot, or run it from the command line:

```sh
godot --path game
```

The main scene is a figure-eight test circuit (1.9 km, one straight crossing over the other on a 7 m bridge) with the drivable prototype car. User arguments: `-- --spawn=<m>` starts that far along the lap (the bridge top is at 1122 m), `-- --camera=cockpit` starts in the cockpit view, `-- --driver=ai` lets the computer drive. The overlay shows the lap times, a rev counter with the gear, the gearbox mode and the speed, and a minimap that turns with the car. `scenes/test_ground.tscn` is a flat, endless grid.

| Action | QWERTY keyboard | AZERTY keyboard | Gamepad |
| --- | --- | --- | --- |
| Throttle | Up / W | Up / Z | Right trigger |
| Brake | Down / S | Down / S | Left trigger |
| Steer | Left, Right / A, D | Left, Right / Q, D | Left stick |
| Shift up / down (a shift while moving makes the gearbox manual; at a stop, down from first is reverse) | R, U or Page Up / F, J or Page Down | same | Right / left shoulder |
| Gearbox automatic or manual | G | G | D-pad down |
| Reset the car on the road nearby | Backspace | Backspace | Start |
| Chase or cockpit camera | C | C | Y |
| Telemetry overlay | F3 / T | F3 / T | Back |
| Minimap fixed or rotating | M | M | D-pad up |

The driving keys are bound by their position on the keyboard, so ZQSD on an AZERTY keyboard is WASD on a QWERTY one; the keys chosen for their initial (G, C, T, M) follow the letter printed on the key.

The bindings are set in `game/settings/controls.tres`; [the settings guide](game/settings/README.md) explains this file and every other tuning value.

On the flat test ground, a scripted driver checks the physics without a window (acceleration, top speed, braking, rest, steady circle); it exits with code 1 when a check fails, and `--trace` prints the telemetry every second:

```sh
godot --headless --path game --fixed-fps 240 res://scenes/test_ground.tscn -- --autotest
```

`scenes/showroom.tscn` displays an imported car (`-- --angle=39.4` for a fixed view).

## Car configurator

Single source of the car's 3D model: a car is a JSON file, exported as a `.glb` that imports directly into Godot 4 (meters, Y up, front towards +Z, breakable parts in a hierarchy with their settings as glTF extras). Online version: https://claude.ai/artifact/XfZEbqZbQPMcFz83EqYp2y

```sh
cd tools/car-configurator
npm install
npm run dev                                      # web interface
npm run glb -- cars/prototype-01.json ../../game/assets/cars/prototype-01.glb
```

Details in [tools/car-configurator/README.md](tools/car-configurator/README.md).

## License

All rights reserved, see [LICENSE](LICENSE).
