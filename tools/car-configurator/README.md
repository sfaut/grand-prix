# Single-seater configurator (v0.2)

Vue 3 + Vite + TypeScript + Three.js app. The TypeScript generator (`src/model/generator.ts`) is
**the single source** of the car's 3D model.

- Online, no install: https://claude.ai/artifact/XfZEbqZbQPMcFz83EqYp2y
- Locally: `npm install`, then `npm run dev` (or open `dist/index.html` after `npm run build`).

## The parameter file (JSON)

One car = one JSON file (`src/model/parameters.ts` describes every field, `cars/` holds two examples).
A partial JSON is accepted: missing fields take their default value.

- `axles`: list of axles (position, track, radius, width, steering, driven). Add `F2` for six wheels.
- `chassis`, `nose`, `frontWing`, `rearWing`, `sidepods`, `engineCover`, `airbox`, `floor`, `options`: shapes.
- `palette`: 10 colors, one per exported material (`Team_Primary`, `Team_Secondary`, `Team_Accent`, `Carbon`, `Rim`, `Tyre`, `Suspension`, `Helmet`, `Visor`, `Dark`).
- `livery`: 21 livery zones, each pointing to a palette color.
- `breakage`: per part type (28 types): `breakable`, `detachable`, `health`, `mass_kg`, `aero_loss` (share of downforce lost), `debris`.

## Command-line tools

- `npm run glb -- cars/six-wheeler.json output.glb`: generates the .glb with Node only.
- `npm run render -- cars/six-wheeler.json renders/`: screenshots of the 5 views + exploded view + .glb, through headless Chrome (run `npm run build` first; set `CHROME` to the browser path). The `renders/` folder is not versioned.

## The .glb

- Meters, Y up, car front towards +Z, driver's left towards +X, origin on the ground at mid-wheelbase.
- Part hierarchy: each part is a child of the part that carries it, with its origin on its attachment point.
  Examples: `Monocoque > Nose > FrontWing > FrontWing_Main_L > FrontWing_Flap_L1`,
  `Monocoque > Suspension_F_L > Upright_F_L (steering pivot) > Wheel_F_L (spin axis X)`.
- Each node carries its breakage settings as glTF extras (`part`, `attach_to`, `breakable`, `detachable`, `health`, `mass_kg`, `aero_loss`, `debris`, plus `axle`, `side`, `radius`, `width`, `steer`, `driven` for wheels).
  The root node `Car` also carries the full JSON (`params_json`).
- In the published page, the export gives a .zip (the .glb and the .json): the platform does not allow downloading a .glb directly.
