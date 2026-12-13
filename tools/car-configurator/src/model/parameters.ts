// Full description of a single-seater: this JSON file is the single source of truth.
// The app edits it, Claude can write it, and the generator turns it into a
// Three.js scene, then into a .glb for Godot.

export const FORMAT_VERSION = 2

/** Palette color slots. One slot = one material in the .glb. */
export const SLOTS = [
  'primary', 'secondary', 'accent', 'carbon', 'rim', 'tyre',
  'suspension', 'helmet', 'visor', 'dark',
] as const
export type Slot = typeof SLOTS[number]

export const SLOT_LABELS: Record<Slot, string> = {
  primary: 'Primary', secondary: 'Secondary', accent: 'Accent',
  carbon: 'Carbon', rim: 'Rims', tyre: 'Tyres', suspension: 'Suspension',
  helmet: 'Helmet', visor: 'Visor', dark: 'Air intakes / cockpit',
}

/** Exported material name for each slot (the one to target in Godot). */
export const MATERIALS: Record<Slot, string> = {
  primary: 'Team_Primary', secondary: 'Team_Secondary', accent: 'Team_Accent',
  carbon: 'Carbon', rim: 'Rim', tyre: 'Tyre', suspension: 'Suspension',
  helmet: 'Helmet', visor: 'Visor', dark: 'Dark',
}

/** Livery zones: each zone picks a palette slot. */
export const ZONES = {
  monocoque: 'Monocoque',
  noseBody: 'Nose',
  noseCone: 'Nose cone',
  frontWingMain: 'Front wing: main plane',
  frontWingFlaps: 'Front wing: flaps',
  frontWingEndplates: 'Front wing: endplates',
  rearWingMain: 'Rear wing: main plane',
  rearWingFlaps: 'Rear wing: flaps',
  rearWingEndplates: 'Rear wing: endplates',
  rearWingBeam: 'Rear wing: beam wing',
  sidepods: 'Sidepods',
  sidepodTops: 'Sidepod tops',
  engineCover: 'Engine cover',
  engineFin: 'Shark fin',
  airbox: 'Airbox / roll hoop',
  mirrors: 'Mirrors',
  deflectors: 'Deflectors',
  floor: 'Floor',
  helmet: 'Helmet',
  helmetStripe: 'Helmet stripe',
  rims: 'Rims',
} as const
export type Zone = keyof typeof ZONES

/** Part types: each type has its own breakage settings. */
export const PART_TYPES = {
  monocoque: 'Monocoque',
  cockpit: 'Cockpit',
  driver: 'Driver',
  mirror: 'Mirror',
  deflector: 'Deflector',
  nose: 'Nose',
  nose_cone: 'Nose cone',
  front_wing: 'Front wing (pylons)',
  front_wing_main: 'Front wing: half plane',
  front_wing_flap: 'Front wing: flap',
  front_wing_endplate: 'Front wing: endplate',
  sidepod: 'Sidepod',
  roll_hoop: 'Roll hoop / airbox',
  engine_cover: 'Engine cover',
  engine_fin: 'Shark fin',
  floor: 'Floor',
  diffuser: 'Diffuser',
  gearbox: 'Gearbox',
  rear_wing: 'Rear wing (pillar)',
  rear_wing_main: 'Rear wing: main plane',
  rear_wing_flap: 'Rear wing: flap',
  rear_wing_endplate: 'Rear wing: endplate',
  rear_wing_beam: 'Rear wing: beam wing',
  suspension: 'Suspension (corner)',
  wishbone: 'Wishbone',
  pushrod: 'Pushrod',
  upright: 'Upright',
  wheel: 'Wheel',
} as const
export type PartType = keyof typeof PART_TYPES

export interface BreakageSettings {
  /** The part can break. */
  breakable: boolean
  /** The part can come off and fall onto the track. */
  detachable: boolean
  /** Hit points (impact absorbed before breaking). */
  health: number
  /** Indicative mass in kg (debris). */
  mass_kg: number
  /** Share of aerodynamic downforce lost when the part is missing (0 to 1). */
  aero_loss: number
  /** Number of debris pieces spawned on breakage (hint for the game). */
  debris: number
}

export interface Axle {
  id: string          // "F", "R", or "F2" for a six-wheeler
  y: number           // longitudinal position in m (negative = front)
  track: number       // track width (distance between wheels) in m
  radius: number      // wheel radius in m
  width: number       // tyre width in m
  steer: boolean
  driven: boolean
}

export interface Parameters {
  format: number
  name: string
  axles: Axle[]
  chassis: { width: number; height: number }
  nose: { length: number; tipHeight: number; tipWidth: number; coneLength: number }
  frontWing: { span: number; chord: number; height: number; flaps: number; flapAngle: number; endplateHeight: number }
  rearWing: { height: number; span: number; chord: number; flaps: number; flapAngle: number; endplateLength: number; beamWing: boolean }
  sidepods: { width: number; height: number; frontY: number; rearY: number; undercut: number }
  engineCover: { height: number; fin: boolean }
  airbox: { height: number; style: 'airbox' | 'hoop' }
  floor: { width: number; diffuserHeight: number }
  options: { mirrors: boolean; deflectors: boolean; driver: boolean; wheelSegments: number }
  palette: { name: string; colors: Record<Slot, string> }
  livery: Record<Zone, Slot>
  breakage: Record<PartType, BreakageSettings>
}

const breakage = (breakable: boolean, detachable: boolean, health: number,
  mass_kg: number, aero_loss = 0, debris = 0): BreakageSettings =>
  ({ breakable, detachable, health, mass_kg, aero_loss, debris })

export const DEFAULT_BREAKAGE: Record<PartType, BreakageSettings> = {
  monocoque: breakage(false, false, 1000, 60),
  cockpit: breakage(false, false, 1000, 1),
  driver: breakage(false, false, 1000, 5),
  mirror: breakage(true, true, 10, 0.5, 0, 2),
  deflector: breakage(true, true, 25, 1.5, 0.03, 3),
  nose: breakage(true, true, 120, 6, 0.05, 4),
  nose_cone: breakage(true, true, 40, 2, 0.01, 4),
  front_wing: breakage(true, true, 80, 2, 0.05, 2),
  front_wing_main: breakage(true, true, 50, 2.5, 0.12, 4),
  front_wing_flap: breakage(true, true, 20, 0.8, 0.04, 2),
  front_wing_endplate: breakage(true, true, 15, 0.6, 0.02, 2),
  sidepod: breakage(true, true, 90, 10, 0.02, 5),
  roll_hoop: breakage(false, false, 500, 4),
  engine_cover: breakage(true, true, 60, 6, 0.02, 4),
  engine_fin: breakage(true, true, 15, 0.5, 0, 2),
  floor: breakage(true, false, 200, 14, 0.15, 6),
  diffuser: breakage(true, true, 60, 4, 0.12, 4),
  gearbox: breakage(false, false, 400, 40),
  rear_wing: breakage(true, true, 100, 3, 0.10, 3),
  rear_wing_main: breakage(true, true, 60, 3, 0.15, 4),
  rear_wing_flap: breakage(true, true, 30, 1, 0.06, 2),
  rear_wing_endplate: breakage(true, true, 25, 1.2, 0.03, 2),
  rear_wing_beam: breakage(true, true, 30, 1, 0.03, 2),
  suspension: breakage(true, true, 150, 0, 0, 0),
  wishbone: breakage(true, true, 60, 1.5, 0, 2),
  pushrod: breakage(true, true, 40, 0.6, 0, 1),
  upright: breakage(true, true, 120, 3, 0, 1),
  wheel: breakage(false, true, 200, 12, 0, 0),
}

export const DEFAULT_LIVERY: Record<Zone, Slot> = {
  monocoque: 'primary', noseBody: 'primary', noseCone: 'secondary',
  frontWingMain: 'secondary', frontWingFlaps: 'secondary', frontWingEndplates: 'primary',
  rearWingMain: 'secondary', rearWingFlaps: 'secondary', rearWingEndplates: 'primary',
  rearWingBeam: 'carbon', sidepods: 'primary', sidepodTops: 'accent',
  engineCover: 'primary', engineFin: 'secondary', airbox: 'secondary',
  mirrors: 'primary', deflectors: 'carbon', floor: 'carbon',
  helmet: 'helmet', helmetStripe: 'secondary', rims: 'rim',
}

export interface Palette { name: string; colors: Record<Slot, string>; group?: string }

const base = { carbon: '#1b1c1f', rim: '#8c9096', tyre: '#101010', suspension: '#2c2e33', visor: '#11161d', dark: '#08090a' }

/** Builds a built-in palette (original colors, no real team). */
const pal = (group: string, name: string, primary: string, secondary: string, accent: string, extra: Partial<Record<Slot, string>> = {}): Palette =>
  ({ group, name, colors: { ...base, primary, secondary, accent, helmet: accent, ...extra } })
const G1 = 'Originals', G3 = 'Three colors', GC = 'Classics (1 or 2 colors)'

/** Built-in palettes: colors only, evocative names, no real team, brand or sponsor. */
export const PALETTES: Palette[] = [
  pal(G1, 'Lagoon', '#0a7a80', '#f7c21a', '#f4f4f0'),
  pal(G1, 'Ember', '#7a1023', '#d9a441', '#efe6d2'),
  pal(G1, 'Glacier', '#eef1f5', '#3fa9f5', '#0d2a4a', { helmet: '#3fa9f5' }),
  pal(G1, 'Fir', '#0f4d2e', '#e8e1c9', '#c2402b', { helmet: '#e8e1c9' }),
  pal(G1, 'Night', '#15161a', '#e0287d', '#2bd4e0', { carbon: '#2a2b30' }),
  pal(G1, 'Citrus', '#f2711c', '#2b2d33', '#ffffff'),
  // Three colors
  pal(G3, 'Tricolor', '#1d3f8f', '#f4f4f0', '#d22b2b'),
  pal(G3, 'Reef', '#14a3a8', '#ff6f59', '#f2e3c6'),
  pal(G3, 'Aurora', '#4b2a7b', '#ff5fa2', '#ffd23f'),
  pal(G3, 'Desert', '#c8742c', '#1c2541', '#efe2c2'),
  pal(G3, 'Neon', '#111114', '#b6f23a', '#7b2ff7', { carbon: '#26272c' }),
  pal(G3, 'Riviera', '#f4f4f0', '#1aa6b7', '#f2a33a'),
  // Classics: the great colors of motor racing
  pal(GC, 'Italian racing red', '#c8102e', '#c8102e', '#8e0b20', { helmet: '#ffd100' }),
  pal(GC, 'British racing green', '#0b3d2e', '#0b3d2e', '#e8e1c9', { helmet: '#e8e1c9' }),
  pal(GC, 'French racing blue', '#1f4fa3', '#1f4fa3', '#f4f4f0'),
  pal(GC, 'Racing silver', '#c3c7cc', '#c3c7cc', '#2b2d33', { helmet: '#f4f4f0' }),
  pal(GC, 'Papaya', '#ff8000', '#ff8000', '#1d1f24'),
  pal(GC, 'Black and gold', '#121212', '#c9a227', '#c9a227', { carbon: '#262626', rim: '#c9a227' }),
  pal(GC, 'Red and white', '#f4f4f0', '#d0021b', '#d0021b'),
  pal(GC, 'White and sun red', '#f4f4f0', '#c8102e', '#f4f4f0', { helmet: '#c8102e' }),
  pal(GC, 'Sky and orange', '#8fc6e8', '#f28c28', '#f28c28'),
  pal(GC, 'Midnight blue and yellow', '#0b2a6f', '#ffd200', '#ffd200'),
  pal(GC, 'Green and gold', '#0a7a3e', '#ffcc00', '#ffcc00'),
  pal(GC, 'All black', '#141416', '#141416', '#3a3b40', { carbon: '#26272b', rim: '#3a3b40', helmet: '#141416' }),
]

/** Returns the default car (Prototype 01). */
export function defaultParameters(): Parameters {
  return {
    format: FORMAT_VERSION,
    name: 'Prototype 01',
    axles: [
      { id: 'F', y: -1.80, track: 1.62, radius: 0.330, width: 0.30, steer: true, driven: false },
      { id: 'R', y: 1.80, track: 1.56, radius: 0.345, width: 0.40, steer: false, driven: true },
    ],
    chassis: { width: 0.38, height: 0.64 },
    nose: { length: 1.36, tipHeight: 0.245, tipWidth: 0.08, coneLength: 0.30 },
    frontWing: { span: 1.73, chord: 0.36, height: 0.09, flaps: 1, flapAngle: 18, endplateHeight: 0.26 },
    rearWing: { height: 0.78, span: 0.98, chord: 0.28, flaps: 1, flapAngle: 14, endplateLength: 0.56, beamWing: true },
    sidepods: { width: 0.76, height: 0.48, frontY: -0.45, rearY: 1.50, undercut: 0.2 },
    engineCover: { height: 0.86, fin: false },
    airbox: { height: 0.98, style: 'airbox' },
    floor: { width: 0.72, diffuserHeight: 0.17 },
    options: { mirrors: true, deflectors: true, driver: true, wheelSegments: 14 },
    palette: structuredClone(PALETTES[0]),
    livery: { ...DEFAULT_LIVERY },
    breakage: structuredClone(DEFAULT_BREAKAGE),
  }
}

/** Completes a partial or older JSON with the default values. */
export function normalize(input: unknown): Parameters {
  const d = defaultParameters()
  const e = (input && typeof input === 'object' ? input : {}) as Record<string, any>
  const merge = (a: any, b: any): any => {
    if (b === undefined || b === null) return a
    if (Array.isArray(a)) return Array.isArray(b) ? b : a
    if (typeof a === 'object' && a !== null) {
      const r: any = { ...a }
      if (typeof b !== 'object') return a
      for (const k of Object.keys(b)) r[k] = k in a ? merge(a[k], b[k]) : b[k]
      return r
    }
    return typeof b === typeof a ? b : a
  }
  const p = merge(d, e) as Parameters
  p.format = FORMAT_VERSION
  if (!p.axles.length) p.axles = d.axles
  return p
}
