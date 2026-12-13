# Grand Prix

Original single-seater racing game, developed solo.

A driver's career in an alternate-reality F1: a championship where teams follow very different technical paths, inspired by what once existed (six wheels, turbo, ground effect…). The tone is serious and the priority is believable car physics (weight transfer, drivetrain, tyres), with an arcade mode and a simulation mode in the same game, and local and online multiplayer.

**Inspirations, in spirit only:** Super Monaco GP, Formula One Grand Prix (1991), Virtua Racing and Horizon Chase Turbo. No name, track, visual or sound is taken from them.

## Documents

- [Game design document](docs/game-design.md) (v0.1). The original French version, with two extra diagrams, is a [Claude Doc](https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8).
- [Exploration summary](docs/exploration-summary.md), in French: decisions, open questions and next steps from the exploration phase.

## Layout

```
.
├── docs/
│   ├── game-design.md      Game design document
│   └── exploration-summary.md
├── game/                   Godot 4 project (GDScript, Compatibility renderer)
│   ├── assets/cars/        Cars exported by the configurator (.glb)
│   └── scenes/             Scenes; showroom.tscn checks an imported car
└── tools/
    └── car-configurator/   3D single-seater configurator (Vue 3 + Vite + TypeScript + Three.js)
```

## Game

Engine: **Godot 4.8 with GDScript**, the only Godot language that keeps the browser export. The car physics will be custom (Godot's physics only handles collisions), at a fixed 240 Hz step. Open `game/project.godot` in Godot, or run it from the command line:

```sh
godot --path game
```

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
