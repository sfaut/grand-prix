import * as THREE from 'three'
import { Constructeur, versThree, type V3 } from './maillage'
import {
  EMPLACEMENTS, MATERIAUX, type Emplacement, type Essieu, type Parametres,
  type TypePiece, type Zone,
} from './parametres'

// Générateur de monoplace : Parametres -> THREE.Group nommé "Car".
// Chaque pièce est un nœud séparé, enfant de la pièce qui la porte, avec son
// origine sur son point d'attache. Les métadonnées (userData) partent dans les
// "extras" du glTF.

const RUGOSITE: Record<Emplacement, [number, number]> = {
  primary: [0.45, 0], secondary: [0.45, 0], accent: [0.45, 0], carbon: [0.6, 0],
  rim: [0.35, 0.6], tyre: [0.9, 0], suspension: [0.5, 0.2], helmet: [0.3, 0],
  visor: [0.1, 0.3], dark: [0.85, 0],
}

export function materiaux(p: Parametres): Record<Emplacement, THREE.MeshStandardMaterial> {
  const m = {} as Record<Emplacement, THREE.MeshStandardMaterial>
  for (const e of EMPLACEMENTS) {
    const [roughness, metalness] = RUGOSITE[e]
    m[e] = new THREE.MeshStandardMaterial({
      name: MATERIAUX[e], color: new THREE.Color(p.palette.colors[e]),
      roughness, metalness, flatShading: true,
    })
  }
  return m
}

// Sections de la monocoque : (y, demi-largeur, bas, haut), pour largeur 0.38 / hauteur 0.64.
const MONO = [
  [-1.50, 0.150, 0.14, 0.48], [-1.10, 0.200, 0.10, 0.57], [-0.65, 0.270, 0.07, 0.64],
  [-0.20, 0.340, 0.06, 0.58], [0.30, 0.380, 0.06, 0.60], [0.60, 0.370, 0.06, 0.66],
]

const lerp = (a: number, b: number, t: number) => a + (b - a) * t

/** Section octogonale symétrique. */
function oct(y: number, hw: number, zb: number, zt: number): V3[] {
  const h = zt - zb
  return [
    [-hw * 0.7, y, zb], [hw * 0.7, y, zb], [hw, y, zb + h * 0.22], [hw, y, zt - h * 0.3],
    [hw * 0.6, y, zt], [-hw * 0.6, y, zt], [-hw, y, zt - h * 0.3], [-hw, y, zb + h * 0.22],
  ]
}

/** Profil d'aile (losange) en (y, z), depuis le bord d'attaque. */
function profil(le: [number, number], corde: number, angleDeg: number) {
  const a = (angleDeg * Math.PI) / 180
  const d = [Math.cos(a), Math.sin(a)], n = [-Math.sin(a), Math.cos(a)]
  const pt = (u: number, v: number): [number, number] =>
    [le[0] + d[0] * u * corde + n[0] * v * corde, le[1] + d[1] * u * corde + n[1] * v * corde]
  return { le, top: pt(0.35, 0.07), te: pt(1, 0), bot: pt(0.4, -0.035) }
}
type Profil = ReturnType<typeof profil>
const anneauProfil = (x: number, f: Profil): V3[] =>
  [f.le, f.top, f.te, f.bot].map(([y, z]) => [x, y, z] as V3)

export interface ResultatGeneration {
  racine: THREE.Group
  triangles: number
  pieces: number
}

export function generer(p: Parametres): ResultatGeneration {
  const mats = materiaux(p)
  const L = p.livery
  const z = (zone: Zone): Emplacement => L[zone]
  const origines = new Map<THREE.Object3D, V3>()
  let triangles = 0, pieces = 0

  const racine = new THREE.Group()
  racine.name = 'Car'
  origines.set(racine, [0, 0, 0])

  const sw = p.chassis.width / 0.38, sh = p.chassis.height / 0.64
  const mono = MONO.map(([y, hw, zb, zt]) => [y, hw * sw, zb, zt * sh] as const)
  const monoA = (y: number) => {
    const yy = Math.min(Math.max(y, mono[0][0]), mono[mono.length - 1][0])
    for (let i = 0; i + 1 < mono.length; i++) {
      const a = mono[i], b = mono[i + 1]
      if (yy >= a[0] && yy <= b[0]) {
        const t = (yy - a[0]) / (b[0] - a[0])
        return { hw: lerp(a[1], b[1], t), zb: lerp(a[2], b[2], t), zt: lerp(a[3], b[3], t) }
      }
    }
    return { hw: mono[0][1], zb: mono[0][2], zt: mono[0][3] }
  }
  const ys = p.axles.map((a) => a.y)
  const yR = Math.max(...ys)

  function piece(nom: string, type: TypePiece, c: Constructeur | null, origine: V3,
    parent: THREE.Object3D, extra: Record<string, unknown> = {}): THREE.Object3D {
    let obj: THREE.Object3D
    if (c && c.faces.length) {
      const { geometrie, slots } = c.geometrie(origine)
      obj = new THREE.Mesh(geometrie, slots.map((s) => mats[s]))
      triangles += c.triangles
    } else {
      obj = new THREE.Group()
    }
    obj.name = nom
    const po = origines.get(parent)!
    obj.position.copy(versThree([origine[0] - po[0], origine[1] - po[1], origine[2] - po[2]]))
    obj.userData = { part: type, attach_to: parent === racine ? '' : parent.name, ...p.breakage[type], ...extra }
    origines.set(obj, origine)
    parent.add(obj)
    pieces++
    return obj
  }

  // --- Monocoque, cockpit, pilote --------------------------------------------
  let c = new Constructeur()
  c.loft(mono.map(([y, hw, zb, zt]) => oct(y, hw, zb, zt)), z('monocoque'), 'carbon', 'carbon')
  const monocoque = piece('Monocoque', 'monocoque', c, [0, -0.4, 0.3], racine)

  c = new Constructeur()
  const cockpitY = [-0.55, -0.2, 0.25]
  c.loft(cockpitY.map((y) => {
    const s = monoA(y), w = s.hw * 0.55
    return [[-w, y, s.zt - 0.03], [w, y, s.zt - 0.03], [w, y, s.zt + 0.006], [-w, y, s.zt + 0.006]] as V3[]
  }), 'dark', 'dark', 'dark')
  const cockpit = piece('Cockpit', 'cockpit', c, [0, -0.15, monoA(-0.15).zt], monocoque)

  if (p.options.driver) {
    c = new Constructeur()
    const r = 0.13, ct: V3 = [0, -0.05, monoA(-0.05).zt + 0.08]
    const lat = 5, lon = 8
    const anneaux: V3[][] = []
    for (let i = 1; i < lat; i++) {
      const a = (Math.PI * i) / lat
      anneaux.push(Array.from({ length: lon }, (_, j) => [
        ct[0] + r * Math.sin(a) * Math.cos((2 * Math.PI * j) / lon),
        ct[1] + r * Math.sin(a) * Math.sin((2 * Math.PI * j) / lon),
        ct[2] + r * Math.cos(a)] as V3))
    }
    // anneau 1 -> 2 : bande du casque
    for (let i = 0; i + 1 < anneaux.length; i++) {
      c.loft([anneaux[i], anneaux[i + 1]], i === 1 ? z('helmetStripe') : z('helmet'), null, null, { interieur: ct })
    }
    const top: V3 = [ct[0], ct[1], ct[2] + r], bas: V3 = [ct[0], ct[1], ct[2] - r]
    for (let j = 0; j < lon; j++) {
      const k = (j + 1) % lon
      c.face([top, anneaux[0][j], anneaux[0][k]], z('helmet'), ct)
      c.face([bas, anneaux[lat - 2][k], anneaux[lat - 2][j]], z('helmet'), ct)
    }
    c.boite([0, ct[1] - r * 0.92, ct[2] + 0.01], [0.15, 0.03, 0.05], 'visor')
    piece('Driver', 'driver', c, [0, ct[1], ct[2] - 0.11], cockpit)
  }

  // --- Nez et pointe ------------------------------------------------------------
  const n = p.nose
  const yRoot = mono[0][0], yTip = yRoot - n.length
  const yCone = Math.min(yTip + n.coneLength, yRoot - 0.1)
  const racineNez = { hw: mono[0][1], zb: mono[0][2], zt: mono[0][3] }
  const pointe = { hw: n.tipWidth / 2, zb: n.tipHeight - 0.03, zt: n.tipHeight + 0.03 }
  const nezA = (y: number) => {
    const t = (yRoot - y) / (yRoot - yTip)
    return { hw: lerp(racineNez.hw, pointe.hw, t), zb: lerp(racineNez.zb, pointe.zb, t), zt: lerp(racineNez.zt, pointe.zt, t) }
  }
  const secNez = (y: number) => { const s = nezA(y); return oct(y, s.hw, s.zb, s.zt) }
  c = new Constructeur()
  c.loft([secNez(yCone), secNez((yCone + yRoot) / 2), secNez(yRoot)], z('noseBody'), null, 'carbon')
  const nez = piece('Nose', 'nose', c, [0, yRoot, (racineNez.zb + racineNez.zt) / 2], monocoque)
  c = new Constructeur()
  c.loft([secNez(yTip), secNez(yCone)], z('noseCone'), z('noseCone'), 'carbon')
  const sc = nezA(yCone)
  piece('NoseCone', 'nose_cone', c, [0, yCone, (sc.zb + sc.zt) / 2], nez)

  // --- Aileron avant --------------------------------------------------------------
  const fw = p.frontWing
  const yLe = yTip - 0.12
  const principal = profil([yLe, fw.height], fw.chord, 4)
  const volets: Profil[] = []
  let prec = principal, cordePrec = fw.chord
  for (let i = 0; i < fw.flaps; i++) {
    const cf = fw.chord * 0.55 * Math.pow(0.85, i)
    const v = profil([prec.te[0] - 0.12 * cordePrec, prec.te[1] + 0.035], cf, fw.flapAngle * (1 + i * 0.8))
    volets.push(v); prec = v; cordePrec = cf
  }
  const yP = Math.min(yCone + 0.12, yRoot - 0.05)
  const zP = nezA(yP).zb
  c = new Constructeur()
  for (const s of [-1, 1]) {
    c.poutre([s * 0.045, yP, zP + 0.01], [s * 0.07, yLe + fw.chord * 0.35, fw.height + 0.03], 0.018, 0.06, 'carbon')
  }
  const aileronAV = piece('FrontWing', 'front_wing', c, [0, yP, zP], nez)
  const demi = fw.span / 2
  const yFin = Math.max(principal.te[0], ...volets.map((v) => v.te[0])) + 0.03
  for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
    c = new Constructeur()
    c.loft([anneauProfil(0, principal), anneauProfil(s * demi, principal)], z('frontWingMain'), z('frontWingMain'), z('frontWingMain'))
    const plan = piece(`FrontWing_Main_${cote}`, 'front_wing_main', c, [s * 0.06, yLe + fw.chord * 0.4, fw.height], aileronAV, { side: cote })
    volets.forEach((v, i) => {
      c = new Constructeur()
      c.loft([anneauProfil(s * 0.12, v), anneauProfil(s * (demi - 0.01), v)], z('frontWingFlaps'), z('frontWingFlaps'), z('frontWingFlaps'))
      piece(`FrontWing_Flap_${cote}${i + 1}`, 'front_wing_flap', c, [s * 0.12, v.le[0], v.le[1]], plan, { side: cote, index: i + 1 })
    })
    c = new Constructeur()
    const zb = fw.height - 0.05
    c.plaque(s * (demi + 0.01), 0.02, [[yLe - 0.02, zb], [yFin, zb], [yFin, zb + fw.endplateHeight], [yLe + 0.06, zb + fw.endplateHeight * 0.8]], z('frontWingEndplates'))
    piece(`FrontWing_Endplate_${cote}`, 'front_wing_endplate', c, [s * (demi + 0.01), yLe + fw.chord / 2, fw.height], plan, { side: cote })
  }

  // --- Boîte de vitesses et aileron arrière ---------------------------------------
  c = new Constructeur()
  c.boite([0, yR + 0.12, 0.29], [0.22, 0.56, 0.24], 'carbon')
  const boite = piece('Gearbox', 'gearbox', c, [0, yR - 0.15, 0.29], monocoque)

  const rw = p.rearWing
  const leAR: [number, number] = [yR + 0.18, rw.height]
  const plAR = profil(leAR, rw.chord, 8)
  const volAR: Profil[] = []
  prec = plAR; cordePrec = rw.chord
  for (let i = 0; i < rw.flaps; i++) {
    const cf = rw.chord * 0.6 * Math.pow(0.85, i)
    const v = profil([prec.te[0] - 0.1 * cordePrec, prec.te[1] + 0.03], cf, 8 + rw.flapAngle * (1 + i * 0.6))
    volAR.push(v); prec = v; cordePrec = cf
  }
  const yMat = leAR[0] + rw.chord * 0.4
  c = new Constructeur()
  c.boite([0, yMat, (0.41 + rw.height) / 2], [0.03, 0.14, rw.height - 0.41], 'carbon')
  const aileronAR = piece('RearWing', 'rear_wing', c, [0, yMat, 0.41], boite)
  const demiAR = rw.span / 2
  c = new Constructeur()
  c.loft([anneauProfil(-demiAR, plAR), anneauProfil(demiAR, plAR)], z('rearWingMain'), z('rearWingMain'), z('rearWingMain'))
  const planAR = piece('RearWing_Main', 'rear_wing_main', c, [0, yMat, rw.height], aileronAR)
  volAR.forEach((v, i) => {
    c = new Constructeur()
    c.loft([anneauProfil(-demiAR, v), anneauProfil(demiAR, v)], z('rearWingFlaps'), z('rearWingFlaps'), z('rearWingFlaps'))
    piece(`RearWing_Flap_${i + 1}`, 'rear_wing_flap', c, [0, v.le[0], v.le[1]], planAR, { index: i + 1 })
  })
  const zHaut = Math.max(plAR.top[1], ...volAR.map((v) => Math.max(v.te[1], v.top[1]))) + 0.04
  const yDeb = leAR[0] - 0.03, yFinAR = Math.max(leAR[0] - 0.03 + rw.endplateLength, prec.te[0] + 0.02)
  for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
    c = new Constructeur()
    c.plaque(s * (demiAR + 0.0125), 0.025, [[yDeb, 0.30], [yFinAR, 0.30], [yFinAR, zHaut], [yDeb, zHaut - 0.03]], z('rearWingEndplates'))
    piece(`RearWing_Endplate_${cote}`, 'rear_wing_endplate', c, [s * (demiAR + 0.0125), yMat, rw.height], planAR, { side: cote })
  }
  if (rw.beamWing) {
    c = new Constructeur()
    const bw = profil([yR + 0.26, 0.40], 0.24, 10)
    c.loft([anneauProfil(-demiAR, bw), anneauProfil(demiAR, bw)], z('rearWingBeam'), z('rearWingBeam'), z('rearWingBeam'))
    piece('RearWing_Beam', 'rear_wing_beam', c, [0, yR + 0.3, 0.41], aileronAR)
  }

  // --- Capot moteur, aileron de requin, arceau ----------------------------------
  const ec = p.engineCover
  const y0 = 0.5, y3 = yR + 0.15
  const secCapot = [
    [y0, 0.36 * sw, 0.12, ec.height], [lerp(y0, y3, 0.3), 0.30 * sw, 0.14, ec.height - 0.12],
    [lerp(y0, y3, 0.65), 0.20, 0.16, ec.height - 0.28], [y3, 0.11, 0.18, 0.42],
  ] as const
  const hautCapot = (y: number) => {
    for (let i = 0; i + 1 < secCapot.length; i++) {
      const a = secCapot[i], b = secCapot[i + 1]
      if (y >= a[0] && y <= b[0]) return lerp(a[3], b[3], (y - a[0]) / (b[0] - a[0]))
    }
    return 0.42
  }
  c = new Constructeur()
  c.loft(secCapot.map(([y, hw, zb, zt]) => oct(y, hw, zb, zt)), z('engineCover'), 'carbon', 'carbon')
  const capot = piece('EngineCover', 'engine_cover', c, [0, 0.55, 0.45], monocoque)
  if (ec.fin) {
    const ya = secCapot[1][0], yb = y3 - 0.1
    c = new Constructeur()
    c.plaque(0, 0.012, [[ya, hautCapot(ya) - 0.02], [yb, hautCapot(yb) - 0.02], [yb, hautCapot(yb) + 0.22], [ya + 0.15, hautCapot(ya) + 0.06]], z('engineFin'))
    piece('EngineFin', 'engine_fin', c, [0, ya, hautCapot(ya)], capot)
  }

  const ab = p.airbox, zbA = 0.58 * sh
  const secA = ab.style === 'airbox'
    ? [[0.12, 0.10, ab.height], [0.30, 0.14, ab.height - 0.01], [0.56, 0.16, ab.height - 0.10]]
    : [[0.20, 0.05, ab.height], [0.34, 0.07, ab.height - 0.02], [0.56, 0.10, ab.height - 0.12]]
  c = new Constructeur()
  c.loft(secA.map(([y, hw, zt]) => oct(y, hw, zbA, zt)), z('airbox'), ab.style === 'airbox' ? 'dark' : z('airbox'), z('airbox'))
  piece('RollHoop', 'roll_hoop', c, [0, 0.3, zbA], monocoque)

  // --- Pontons ----------------------------------------------------------------
  const sp = p.sidepods
  const xiA = (y: number) => (y <= mono[mono.length - 1][0] ? monoA(y).hw * 0.8 : 0.2)
  for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
    const anneau = (y: number, xo: number, zb: number, zt: number, xi = xiA(y)): V3[] => {
      const ch = Math.min(0.12, (xo - xi) * 0.4, (zt - zb) * 0.4)
      const pts: [number, number][] = [[xi, zb], [xo - 0.04, zb], [xo, zb + 0.04], [xo, zt - ch], [xo - ch, zt], [xi, zt]]
      return pts.map(([x, zz]) => [s * x, y, zz] as V3)
    }
    const W = sp.width, H = sp.height, yf = sp.frontY, yr = sp.rearY
    c = new Constructeur()
    c.loft([
      anneau(yf, W - 0.02, 0.08 + sp.undercut * 0.14, H - 0.02),
      anneau(yf + 0.2, W, 0.07 + sp.undercut * 0.10, H),
      anneau(lerp(yf, yr, 0.55), W - 0.05, 0.07, H - 0.03),
      anneau(yr - 0.4, 0.30 + (W - 0.30) * 0.5, 0.09, H * 0.73),
      anneau(yr, 0.28, 0.12, 0.25, 0.2),
    ], (seg) => (seg === 3 || seg === 4 ? z('sidepodTops') : z('sidepods')), 'dark', 'carbon')
    piece(`Sidepod_${cote}`, 'sidepod', c, [s * 0.3, 0.2, 0.27], monocoque, { side: cote })
  }

  // --- Fond plat et diffuseur ----------------------------------------------------------
  const fl = p.floor, ep = 0.02
  const anneauFond = (y: number, hw: number, zz: number): V3[] => [[-hw, y, zz], [hw, y, zz], [hw, y, zz + ep], [-hw, y, zz + ep]]
  c = new Constructeur()
  c.loft([anneauFond(-0.75, 0.25, 0.03), anneauFond(-0.45, fl.width, 0.03), anneauFond(yR - 0.5, fl.width, 0.03),
    anneauFond(yR - 0.25, fl.width * 0.7, 0.03), anneauFond(yR - 0.1, 0.5, 0.03)], z('floor'), z('floor'), z('floor'))
  const fond = piece('Floor', 'floor', c, [0, 0.4, 0.04], monocoque)
  c = new Constructeur()
  c.loft([anneauFond(yR - 0.1, 0.5, 0.03), anneauFond(yR + 0.05, 0.5, 0.045), anneauFond(yR + 0.35, 0.5, fl.diffuserHeight)],
    z('floor'), z('floor'), z('floor'))
  piece('Diffuser', 'diffuser', c, [0, yR - 0.1, 0.04], fond)

  // --- Déflecteurs et rétroviseurs ------------------------------------------------------
  for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
    if (p.options.deflectors) {
      c = new Constructeur()
      const xi = monoA(-1.0).hw * 0.9, xd = 0.46
      c.poutre([s * xi, -1.0, 0.2], [s * xd, -1.0, 0.2], 0.02, 0.02, 'carbon')
      c.plaque(s * xd, 0.015, [[-1.3, 0.06], [-0.8, 0.06], [-0.8, 0.34], [-1.12, 0.3]], z('deflectors'))
      piece(`Deflector_${cote}`, 'deflector', c, [s * xi, -1.0, 0.2], monocoque, { side: cote })
    }
    if (p.options.mirrors) {
      const sm = monoA(-0.52)
      const pied: V3 = [s * sm.hw * 0.75, -0.52, sm.zt - 0.03]
      c = new Constructeur()
      c.poutre(pied, [s * (sm.hw * 0.75 + 0.16), -0.56, sm.zt + 0.05], 0.015, 0.015, 'carbon')
      c.boite([s * (sm.hw * 0.75 + 0.19), -0.56, sm.zt + 0.06], [0.11, 0.03, 0.05], z('mirrors'))
      piece(`Mirror_${cote}`, 'mirror', c, pied, monocoque, { side: cote })
    }
  }

  // --- Suspensions et roues --------------------------------------------------------------
  for (const essieu of p.axles) {
    for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
      coin(essieu, s, cote)
    }
  }

  function coin(e: Essieu, s: number, cote: string) {
    const r = e.radius, y = e.y, id = `${e.id}_${cote}`
    const xIn = s * 0.12, xOut = s * (e.track / 2 - e.width / 2 + 0.02)
    const avant = e.y < 0
    const support = avant ? monocoque : boite
    const susp = piece(`Suspension_${id}`, 'suspension', null, [xIn, y, 0.31], support, { axle: e.id, side: cote })
    for (const [nom, zi, zo] of [['Lower', 0.22, r - 0.11], ['Upper', 0.40, r + 0.11]] as const) {
      c = new Constructeur()
      c.poutre([xIn, y - 0.22, zi], [xOut, y, zo], 0.028, 0.017, 'suspension')
      c.poutre([xIn, y + 0.22, zi], [xOut, y, zo], 0.028, 0.017, 'suspension')
      piece(`Wishbone_${nom}_${id}`, 'wishbone', c, [xIn, y, zi], susp, { axle: e.id, side: cote })
    }
    c = new Constructeur()
    c.poutre([s * 0.14, y + 0.05, 0.46], [xOut * 0.97, y + 0.02, r - 0.09], 0.022, 0.022, 'suspension')
    piece(`Pushrod_${id}`, 'pushrod', c, [s * 0.14, y + 0.05, 0.46], susp, { axle: e.id, side: cote })
    c = new Constructeur()
    const xU = xOut + s * 0.02
    c.boite([xU, y, r], [0.04, 0.09, 0.26], 'suspension')
    const montant = piece(`Upright_${id}`, 'upright', c, [xU, y, r], susp, { axle: e.id, side: cote, steer: e.steer })

    // Roue : origine sur l'axe, rotation autour de X.
    const nSeg = Math.max(8, Math.round(p.options.wheelSegments))
    const cx = s * e.track / 2, hw = e.width / 2, rr = r * 0.6, retrait = 0.035
    const ct: V3 = [cx, y, r]
    const anneau = (x: number, rad: number): V3[] => Array.from({ length: nSeg }, (_, i) =>
      [cx + x, y + rad * Math.cos((2 * Math.PI * i) / nSeg), r + rad * Math.sin((2 * Math.PI * i) / nSeg)] as V3)
    c = new Constructeur()
    c.loft([anneau(hw, rr), anneau(hw, r), anneau(-hw, r), anneau(-hw, rr)], 'tyre', null, null, { interieur: ct })
    for (const [x, sg] of [[hw, -1], [-hw, 1]]) {
      c.loft([anneau(x, rr), anneau(x + sg * retrait, rr)], z('rims'), null, null, { interieur: ct, inverser: true })
      c.face(anneau(x + sg * retrait, rr), z('rims'), ct)
    }
    piece(`Wheel_${id}`, 'wheel', c, ct, montant, {
      axle: e.id, side: cote, radius: r, width: e.width, steer: e.steer, driven: e.driven,
    })
  }

  const ysTri = p.axles.map((a) => a.y)
  racine.userData = {
    format: p.format, name: p.name,
    wheelbase_m: +(Math.max(...ysTri) - Math.min(...ysTri)).toFixed(3),
    axles: p.axles.map((a) => a.id), front: '+Z', left: '+X',
    params_json: JSON.stringify(p),
  }
  return { racine, triangles, pieces }
}

/** Dimensions hors tout (m) dans le repère Three.js. */
export function dimensions(racine: THREE.Object3D) {
  const b = new THREE.Box3().setFromObject(racine)
  const t = b.getSize(new THREE.Vector3())
  return { longueur: t.z, largeur: t.x, hauteur: t.y }
}
