// Description complète d'une monoplace : ce fichier JSON est la source unique.
// L'application le modifie, Claude peut l'écrire, et le générateur le transforme
// en scène Three.js puis en .glb pour Godot.

export const VERSION_FORMAT = 2

/** Emplacements de couleur de la palette. Un emplacement = un matériau dans le .glb. */
export const EMPLACEMENTS = [
  'primary', 'secondary', 'accent', 'carbon', 'rim', 'tyre',
  'suspension', 'helmet', 'visor', 'dark',
] as const
export type Emplacement = typeof EMPLACEMENTS[number]

export const NOMS_EMPLACEMENTS: Record<Emplacement, string> = {
  primary: 'Principale', secondary: 'Secondaire', accent: 'Accent',
  carbon: 'Carbone', rim: 'Jantes', tyre: 'Pneus', suspension: 'Suspension',
  helmet: 'Casque', visor: 'Visière', dark: 'Prises d\'air / cockpit',
}

/** Nom du matériau exporté pour chaque emplacement (à cibler dans Godot). */
export const MATERIAUX: Record<Emplacement, string> = {
  primary: 'Team_Primary', secondary: 'Team_Secondary', accent: 'Team_Accent',
  carbon: 'Carbon', rim: 'Rim', tyre: 'Tyre', suspension: 'Suspension',
  helmet: 'Helmet', visor: 'Visor', dark: 'Dark',
}

/** Zones de livrée : chaque zone choisit un emplacement de la palette. */
export const ZONES = {
  monocoque: 'Monocoque',
  noseBody: 'Nez',
  noseCone: 'Pointe du nez',
  frontWingMain: 'Aileron AV : plan principal',
  frontWingFlaps: 'Aileron AV : volets',
  frontWingEndplates: 'Aileron AV : dérives',
  rearWingMain: 'Aileron AR : plan principal',
  rearWingFlaps: 'Aileron AR : volets',
  rearWingEndplates: 'Aileron AR : dérives',
  rearWingBeam: 'Aileron AR : beam wing',
  sidepods: 'Pontons',
  sidepodTops: 'Dessus des pontons',
  engineCover: 'Capot moteur',
  engineFin: 'Aileron de requin',
  airbox: 'Prise d\'air / arceau',
  mirrors: 'Rétroviseurs',
  deflectors: 'Déflecteurs',
  floor: 'Fond plat',
  helmet: 'Casque',
  helmetStripe: 'Bande du casque',
  rims: 'Jantes',
} as const
export type Zone = keyof typeof ZONES

/** Types de pièces : chaque type a ses réglages de casse. */
export const TYPES_PIECES = {
  monocoque: 'Monocoque',
  cockpit: 'Cockpit',
  driver: 'Pilote',
  mirror: 'Rétroviseur',
  deflector: 'Déflecteur',
  nose: 'Nez',
  nose_cone: 'Pointe du nez',
  front_wing: 'Aileron AV (pylônes)',
  front_wing_main: 'Aileron AV : demi-plan',
  front_wing_flap: 'Aileron AV : volet',
  front_wing_endplate: 'Aileron AV : dérive',
  sidepod: 'Ponton',
  roll_hoop: 'Arceau / prise d\'air',
  engine_cover: 'Capot moteur',
  engine_fin: 'Aileron de requin',
  floor: 'Fond plat',
  diffuser: 'Diffuseur',
  gearbox: 'Boîte de vitesses',
  rear_wing: 'Aileron AR (mât)',
  rear_wing_main: 'Aileron AR : plan principal',
  rear_wing_flap: 'Aileron AR : volet',
  rear_wing_endplate: 'Aileron AR : dérive',
  rear_wing_beam: 'Aileron AR : beam wing',
  suspension: 'Suspension (coin)',
  wishbone: 'Triangle de suspension',
  pushrod: 'Biellette',
  upright: 'Porte-moyeu',
  wheel: 'Roue',
} as const
export type TypePiece = keyof typeof TYPES_PIECES

export interface ReglageCasse {
  /** La pièce peut se casser. */
  breakable: boolean
  /** La pièce peut se détacher et tomber sur la piste. */
  detachable: boolean
  /** Points de vie (choc absorbé avant casse). */
  health: number
  /** Masse indicative en kg (débris). */
  mass_kg: number
  /** Part de l'appui aérodynamique perdue si la pièce manque (0 à 1). */
  aero_loss: number
  /** Nombre de débris générés à la casse (indication pour le jeu). */
  debris: number
}

export interface Essieu {
  id: string          // "F", "R", ou "F2" pour une six-roues
  y: number           // position longitudinale en m (négatif = avant)
  track: number       // voie (entraxe des roues) en m
  radius: number      // rayon de roue en m
  width: number       // largeur de pneu en m
  steer: boolean
  driven: boolean
}

export interface Parametres {
  format: number
  name: string
  axles: Essieu[]
  chassis: { width: number; height: number }
  nose: { length: number; tipHeight: number; tipWidth: number; coneLength: number }
  frontWing: { span: number; chord: number; height: number; flaps: number; flapAngle: number; endplateHeight: number }
  rearWing: { height: number; span: number; chord: number; flaps: number; flapAngle: number; endplateLength: number; beamWing: boolean }
  sidepods: { width: number; height: number; frontY: number; rearY: number; undercut: number }
  engineCover: { height: number; fin: boolean }
  airbox: { height: number; style: 'airbox' | 'hoop' }
  floor: { width: number; diffuserHeight: number }
  options: { mirrors: boolean; deflectors: boolean; driver: boolean; wheelSegments: number }
  palette: { name: string; colors: Record<Emplacement, string> }
  livery: Record<Zone, Emplacement>
  breakage: Record<TypePiece, ReglageCasse>
}

const casse = (breakable: boolean, detachable: boolean, health: number,
  mass_kg: number, aero_loss = 0, debris = 0): ReglageCasse =>
  ({ breakable, detachable, health, mass_kg, aero_loss, debris })

export const CASSE_DEFAUT: Record<TypePiece, ReglageCasse> = {
  monocoque: casse(false, false, 1000, 60),
  cockpit: casse(false, false, 1000, 1),
  driver: casse(false, false, 1000, 5),
  mirror: casse(true, true, 10, 0.5, 0, 2),
  deflector: casse(true, true, 25, 1.5, 0.03, 3),
  nose: casse(true, true, 120, 6, 0.05, 4),
  nose_cone: casse(true, true, 40, 2, 0.01, 4),
  front_wing: casse(true, true, 80, 2, 0.05, 2),
  front_wing_main: casse(true, true, 50, 2.5, 0.12, 4),
  front_wing_flap: casse(true, true, 20, 0.8, 0.04, 2),
  front_wing_endplate: casse(true, true, 15, 0.6, 0.02, 2),
  sidepod: casse(true, true, 90, 10, 0.02, 5),
  roll_hoop: casse(false, false, 500, 4),
  engine_cover: casse(true, true, 60, 6, 0.02, 4),
  engine_fin: casse(true, true, 15, 0.5, 0, 2),
  floor: casse(true, false, 200, 14, 0.15, 6),
  diffuser: casse(true, true, 60, 4, 0.12, 4),
  gearbox: casse(false, false, 400, 40),
  rear_wing: casse(true, true, 100, 3, 0.10, 3),
  rear_wing_main: casse(true, true, 60, 3, 0.15, 4),
  rear_wing_flap: casse(true, true, 30, 1, 0.06, 2),
  rear_wing_endplate: casse(true, true, 25, 1.2, 0.03, 2),
  rear_wing_beam: casse(true, true, 30, 1, 0.03, 2),
  suspension: casse(true, true, 150, 0, 0, 0),
  wishbone: casse(true, true, 60, 1.5, 0, 2),
  pushrod: casse(true, true, 40, 0.6, 0, 1),
  upright: casse(true, true, 120, 3, 0, 1),
  wheel: casse(false, true, 200, 12, 0, 0),
}

export const LIVREE_DEFAUT: Record<Zone, Emplacement> = {
  monocoque: 'primary', noseBody: 'primary', noseCone: 'secondary',
  frontWingMain: 'secondary', frontWingFlaps: 'secondary', frontWingEndplates: 'primary',
  rearWingMain: 'secondary', rearWingFlaps: 'secondary', rearWingEndplates: 'primary',
  rearWingBeam: 'carbon', sidepods: 'primary', sidepodTops: 'accent',
  engineCover: 'primary', engineFin: 'secondary', airbox: 'secondary',
  mirrors: 'primary', deflectors: 'carbon', floor: 'carbon',
  helmet: 'helmet', helmetStripe: 'secondary', rims: 'rim',
}

export interface Palette { name: string; colors: Record<Emplacement, string>; groupe?: string }

const base = { carbon: '#1b1c1f', rim: '#8c9096', tyre: '#101010', suspension: '#2c2e33', visor: '#11161d', dark: '#08090a' }

/** Palettes d'origine (couleurs originales, aucune écurie réelle). */
const pal = (groupe: string, name: string, primary: string, secondary: string, accent: string, extra: Partial<Record<Emplacement, string>> = {}): Palette =>
  ({ groupe, name, colors: { ...base, primary, secondary, accent, helmet: accent, ...extra } })
const G1 = 'Originales', G3 = 'Trois couleurs', GC = 'Classiques (1 ou 2 couleurs)'

/** Palettes fournies : couleurs seules, noms évocateurs, aucune écurie, marque ni sponsor réels. */
export const PALETTES: Palette[] = [
  pal(G1, 'Lagune', '#0a7a80', '#f7c21a', '#f4f4f0'),
  pal(G1, 'Braise', '#7a1023', '#d9a441', '#efe6d2'),
  pal(G1, 'Glacier', '#eef1f5', '#3fa9f5', '#0d2a4a', { helmet: '#3fa9f5' }),
  pal(G1, 'Sapin', '#0f4d2e', '#e8e1c9', '#c2402b', { helmet: '#e8e1c9' }),
  pal(G1, 'Nuit', '#15161a', '#e0287d', '#2bd4e0', { carbon: '#2a2b30' }),
  pal(G1, 'Agrume', '#f2711c', '#2b2d33', '#ffffff'),
  // Trois couleurs
  pal(G3, 'Tricolore', '#1d3f8f', '#f4f4f0', '#d22b2b'),
  pal(G3, 'Récif', '#14a3a8', '#ff6f59', '#f2e3c6'),
  pal(G3, 'Aurore', '#4b2a7b', '#ff5fa2', '#ffd23f'),
  pal(G3, 'Désert', '#c8742c', '#1c2541', '#efe2c2'),
  pal(G3, 'Néon', '#111114', '#b6f23a', '#7b2ff7', { carbon: '#26272c' }),
  pal(G3, 'Riviera', '#f4f4f0', '#1aa6b7', '#f2a33a'),
  // Classiques : les grandes couleurs de la course automobile
  pal(GC, 'Rouge course italien', '#c8102e', '#c8102e', '#8e0b20', { helmet: '#ffd100' }),
  pal(GC, 'Vert anglais', '#0b3d2e', '#0b3d2e', '#e8e1c9', { helmet: '#e8e1c9' }),
  pal(GC, 'Bleu de France', '#1f4fa3', '#1f4fa3', '#f4f4f0'),
  pal(GC, 'Flèche d\'argent', '#c3c7cc', '#c3c7cc', '#2b2d33', { helmet: '#f4f4f0' }),
  pal(GC, 'Papaye', '#ff8000', '#ff8000', '#1d1f24'),
  pal(GC, 'Noir et or', '#121212', '#c9a227', '#c9a227', { carbon: '#262626', rim: '#c9a227' }),
  pal(GC, 'Rouge et blanc', '#f4f4f0', '#d0021b', '#d0021b'),
  pal(GC, 'Blanc et rouge soleil', '#f4f4f0', '#c8102e', '#f4f4f0', { helmet: '#c8102e' }),
  pal(GC, 'Ciel et orange', '#8fc6e8', '#f28c28', '#f28c28'),
  pal(GC, 'Bleu nuit et jaune', '#0b2a6f', '#ffd200', '#ffd200'),
  pal(GC, 'Vert et or', '#0a7a3e', '#ffcc00', '#ffcc00'),
  pal(GC, 'Noir intégral', '#141416', '#141416', '#3a3b40', { carbon: '#26272b', rim: '#3a3b40', helmet: '#141416' }),
]

export function parametresDefaut(): Parametres {
  return {
    format: VERSION_FORMAT,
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
    livery: { ...LIVREE_DEFAUT },
    breakage: structuredClone(CASSE_DEFAUT),
  }
}

/** Complète un JSON partiel ou ancien avec les valeurs par défaut. */
export function normaliser(entree: unknown): Parametres {
  const d = parametresDefaut()
  const e = (entree && typeof entree === 'object' ? entree : {}) as Record<string, any>
  const fusion = (a: any, b: any): any => {
    if (b === undefined || b === null) return a
    if (Array.isArray(a)) return Array.isArray(b) ? b : a
    if (typeof a === 'object' && a !== null) {
      const r: any = { ...a }
      if (typeof b !== 'object') return a
      for (const k of Object.keys(b)) r[k] = k in a ? fusion(a[k], b[k]) : b[k]
      return r
    }
    return typeof b === typeof a ? b : a
  }
  const p = fusion(d, e) as Parametres
  p.format = VERSION_FORMAT
  if (!p.axles.length) p.axles = d.axles
  return p
}
