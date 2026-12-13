import * as THREE from 'three'
import { MeshBuilder, toThree, type V3 } from './mesh'
import {
  SLOTS, MATERIALS, type Slot, type Axle, type Parameters,
  type PartType, type Zone,
} from './parameters'

// Single-seater generator: Parameters -> THREE.Group named "Car".
// Each part is a separate node, child of the part that carries it, with its
// origin on its attachment point. Metadata (userData) goes into the glTF
// "extras".

const ROUGHNESS: Record<Slot, [number, number]> = {
  primary: [0.45, 0], secondary: [0.45, 0], accent: [0.45, 0], carbon: [0.6, 0],
  rim: [0.35, 0.6], tyre: [0.9, 0], suspension: [0.5, 0.2], helmet: [0.3, 0],
  visor: [0.1, 0.3], dark: [0.85, 0],
}

/** Creates one flat-shaded material per palette slot. */
export function materials(p: Parameters): Record<Slot, THREE.MeshStandardMaterial> {
  const m = {} as Record<Slot, THREE.MeshStandardMaterial>
  for (const s of SLOTS) {
    const [roughness, metalness] = ROUGHNESS[s]
    m[s] = new THREE.MeshStandardMaterial({
      name: MATERIALS[s], color: new THREE.Color(p.palette.colors[s]),
      roughness, metalness, flatShading: true,
    })
  }
  return m
}

// Monocoque sections: (y, half-width, bottom, top), for width 0.38 / height 0.64.
const MONO = [
  [-1.50, 0.150, 0.14, 0.48], [-1.10, 0.200, 0.10, 0.57], [-0.65, 0.270, 0.07, 0.64],
  [-0.20, 0.340, 0.06, 0.58], [0.30, 0.380, 0.06, 0.60], [0.60, 0.370, 0.06, 0.66],
]

const lerp = (a: number, b: number, t: number) => a + (b - a) * t

/** Symmetric octagonal section. */
function oct(y: number, hw: number, zb: number, zt: number): V3[] {
  const h = zt - zb
  return [
    [-hw * 0.7, y, zb], [hw * 0.7, y, zb], [hw, y, zb + h * 0.22], [hw, y, zt - h * 0.3],
    [hw * 0.6, y, zt], [-hw * 0.6, y, zt], [-hw, y, zt - h * 0.3], [-hw, y, zb + h * 0.22],
  ]
}

/** Wing profile (diamond) in (y, z), from the leading edge. */
function airfoil(le: [number, number], chord: number, angleDeg: number) {
  const a = (angleDeg * Math.PI) / 180
  const d = [Math.cos(a), Math.sin(a)], n = [-Math.sin(a), Math.cos(a)]
  const pt = (u: number, v: number): [number, number] =>
    [le[0] + d[0] * u * chord + n[0] * v * chord, le[1] + d[1] * u * chord + n[1] * v * chord]
  return { le, top: pt(0.35, 0.07), te: pt(1, 0), bot: pt(0.4, -0.035) }
}
type Airfoil = ReturnType<typeof airfoil>
const airfoilRing = (x: number, f: Airfoil): V3[] =>
  [f.le, f.top, f.te, f.bot].map(([y, z]) => [x, y, z] as V3)

export interface GenerationResult {
  root: THREE.Group
  triangles: number
  parts: number
}

/** Builds the full car scene graph from its parameters. */
export function generate(p: Parameters): GenerationResult {
  const mats = materials(p)
  const L = p.livery
  const z = (zone: Zone): Slot => L[zone]
  const origins = new Map<THREE.Object3D, V3>()
  let triangles = 0, parts = 0

  const root = new THREE.Group()
  root.name = 'Car'
  origins.set(root, [0, 0, 0])

  const sw = p.chassis.width / 0.38, sh = p.chassis.height / 0.64
  const mono = MONO.map(([y, hw, zb, zt]) => [y, hw * sw, zb, zt * sh] as const)
  const monoAt = (y: number) => {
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

  function part(name: string, type: PartType, c: MeshBuilder | null, origin: V3,
    parent: THREE.Object3D, extra: Record<string, unknown> = {}): THREE.Object3D {
    let obj: THREE.Object3D
    if (c && c.faces.length) {
      const { geometry, slots } = c.geometry(origin)
      obj = new THREE.Mesh(geometry, slots.map((s) => mats[s]))
      triangles += c.triangles
    } else {
      obj = new THREE.Group()
    }
    obj.name = name
    const po = origins.get(parent)!
    obj.position.copy(toThree([origin[0] - po[0], origin[1] - po[1], origin[2] - po[2]]))
    obj.userData = { part: type, attach_to: parent === root ? '' : parent.name, ...p.breakage[type], ...extra }
    origins.set(obj, origin)
    parent.add(obj)
    parts++
    return obj
  }

  // --- Monocoque, cockpit, driver -------------------------------------------------
  let c = new MeshBuilder()
  c.loft(mono.map(([y, hw, zb, zt]) => oct(y, hw, zb, zt)), z('monocoque'), 'carbon', 'carbon')
  const monocoque = part('Monocoque', 'monocoque', c, [0, -0.4, 0.3], root)

  c = new MeshBuilder()
  const cockpitY = [-0.55, -0.2, 0.25]
  c.loft(cockpitY.map((y) => {
    const s = monoAt(y), w = s.hw * 0.55
    return [[-w, y, s.zt - 0.03], [w, y, s.zt - 0.03], [w, y, s.zt + 0.006], [-w, y, s.zt + 0.006]] as V3[]
  }), 'dark', 'dark', 'dark')
  const cockpit = part('Cockpit', 'cockpit', c, [0, -0.15, monoAt(-0.15).zt], monocoque)

  if (p.options.driver) {
    c = new MeshBuilder()
    const r = 0.13, ct: V3 = [0, -0.05, monoAt(-0.05).zt + 0.08]
    const lat = 5, lon = 8
    const rings: V3[][] = []
    for (let i = 1; i < lat; i++) {
      const a = (Math.PI * i) / lat
      rings.push(Array.from({ length: lon }, (_, j) => [
        ct[0] + r * Math.sin(a) * Math.cos((2 * Math.PI * j) / lon),
        ct[1] + r * Math.sin(a) * Math.sin((2 * Math.PI * j) / lon),
        ct[2] + r * Math.cos(a)] as V3))
    }
    // ring 1 -> 2: helmet stripe
    for (let i = 0; i + 1 < rings.length; i++) {
      c.loft([rings[i], rings[i + 1]], i === 1 ? z('helmetStripe') : z('helmet'), null, null, { inside: ct })
    }
    const top: V3 = [ct[0], ct[1], ct[2] + r], bottom: V3 = [ct[0], ct[1], ct[2] - r]
    for (let j = 0; j < lon; j++) {
      const k = (j + 1) % lon
      c.face([top, rings[0][j], rings[0][k]], z('helmet'), ct)
      c.face([bottom, rings[lat - 2][k], rings[lat - 2][j]], z('helmet'), ct)
    }
    c.box([0, ct[1] - r * 0.92, ct[2] + 0.01], [0.15, 0.03, 0.05], 'visor')
    part('Driver', 'driver', c, [0, ct[1], ct[2] - 0.11], cockpit)
  }

  // --- Nose and nose cone -------------------------------------------------------------
  const n = p.nose
  const yRoot = mono[0][0], yTip = yRoot - n.length
  const yCone = Math.min(yTip + n.coneLength, yRoot - 0.1)
  const noseRoot = { hw: mono[0][1], zb: mono[0][2], zt: mono[0][3] }
  const tip = { hw: n.tipWidth / 2, zb: n.tipHeight - 0.03, zt: n.tipHeight + 0.03 }
  const noseAt = (y: number) => {
    const t = (yRoot - y) / (yRoot - yTip)
    return { hw: lerp(noseRoot.hw, tip.hw, t), zb: lerp(noseRoot.zb, tip.zb, t), zt: lerp(noseRoot.zt, tip.zt, t) }
  }
  const noseSection = (y: number) => { const s = noseAt(y); return oct(y, s.hw, s.zb, s.zt) }
  c = new MeshBuilder()
  c.loft([noseSection(yCone), noseSection((yCone + yRoot) / 2), noseSection(yRoot)], z('noseBody'), null, 'carbon')
  const nose = part('Nose', 'nose', c, [0, yRoot, (noseRoot.zb + noseRoot.zt) / 2], monocoque)
  c = new MeshBuilder()
  c.loft([noseSection(yTip), noseSection(yCone)], z('noseCone'), z('noseCone'), 'carbon')
  const sc = noseAt(yCone)
  part('NoseCone', 'nose_cone', c, [0, yCone, (sc.zb + sc.zt) / 2], nose)

  // --- Front wing ---------------------------------------------------------------------
  const fw = p.frontWing
  const yLe = yTip - 0.12
  const mainPlane = airfoil([yLe, fw.height], fw.chord, 4)
  const flaps: Airfoil[] = []
  let prev = mainPlane, prevChord = fw.chord
  for (let i = 0; i < fw.flaps; i++) {
    const cf = fw.chord * 0.55 * Math.pow(0.85, i)
    const v = airfoil([prev.te[0] - 0.12 * prevChord, prev.te[1] + 0.035], cf, fw.flapAngle * (1 + i * 0.8))
    flaps.push(v); prev = v; prevChord = cf
  }
  const yP = Math.min(yCone + 0.12, yRoot - 0.05)
  const zP = noseAt(yP).zb
  c = new MeshBuilder()
  for (const s of [-1, 1]) {
    c.beam([s * 0.045, yP, zP + 0.01], [s * 0.07, yLe + fw.chord * 0.35, fw.height + 0.03], 0.018, 0.06, 'carbon')
  }
  const frontWing = part('FrontWing', 'front_wing', c, [0, yP, zP], nose)
  const half = fw.span / 2
  const yEnd = Math.max(mainPlane.te[0], ...flaps.map((v) => v.te[0])) + 0.03
  for (const [s, side] of [[1, 'L'], [-1, 'R']] as const) {
    c = new MeshBuilder()
    c.loft([airfoilRing(0, mainPlane), airfoilRing(s * half, mainPlane)], z('frontWingMain'), z('frontWingMain'), z('frontWingMain'))
    const plane = part(`FrontWing_Main_${side}`, 'front_wing_main', c, [s * 0.06, yLe + fw.chord * 0.4, fw.height], frontWing, { side })
    flaps.forEach((v, i) => {
      c = new MeshBuilder()
      c.loft([airfoilRing(s * 0.12, v), airfoilRing(s * (half - 0.01), v)], z('frontWingFlaps'), z('frontWingFlaps'), z('frontWingFlaps'))
      part(`FrontWing_Flap_${side}${i + 1}`, 'front_wing_flap', c, [s * 0.12, v.le[0], v.le[1]], plane, { side, index: i + 1 })
    })
    c = new MeshBuilder()
    const zb = fw.height - 0.05
    c.plate(s * (half + 0.01), 0.02, [[yLe - 0.02, zb], [yEnd, zb], [yEnd, zb + fw.endplateHeight], [yLe + 0.06, zb + fw.endplateHeight * 0.8]], z('frontWingEndplates'))
    part(`FrontWing_Endplate_${side}`, 'front_wing_endplate', c, [s * (half + 0.01), yLe + fw.chord / 2, fw.height], plane, { side })
  }

  // --- Gearbox and rear wing ----------------------------------------------------------
  c = new MeshBuilder()
  c.box([0, yR + 0.12, 0.29], [0.22, 0.56, 0.24], 'carbon')
  const gearbox = part('Gearbox', 'gearbox', c, [0, yR - 0.15, 0.29], monocoque)

  const rw = p.rearWing
  const rearLe: [number, number] = [yR + 0.18, rw.height]
  const rearMain = airfoil(rearLe, rw.chord, 8)
  const rearFlaps: Airfoil[] = []
  prev = rearMain; prevChord = rw.chord
  for (let i = 0; i < rw.flaps; i++) {
    const cf = rw.chord * 0.6 * Math.pow(0.85, i)
    const v = airfoil([prev.te[0] - 0.1 * prevChord, prev.te[1] + 0.03], cf, 8 + rw.flapAngle * (1 + i * 0.6))
    rearFlaps.push(v); prev = v; prevChord = cf
  }
  const yPillar = rearLe[0] + rw.chord * 0.4
  c = new MeshBuilder()
  c.box([0, yPillar, (0.41 + rw.height) / 2], [0.03, 0.14, rw.height - 0.41], 'carbon')
  const rearWing = part('RearWing', 'rear_wing', c, [0, yPillar, 0.41], gearbox)
  const rearHalf = rw.span / 2
  c = new MeshBuilder()
  c.loft([airfoilRing(-rearHalf, rearMain), airfoilRing(rearHalf, rearMain)], z('rearWingMain'), z('rearWingMain'), z('rearWingMain'))
  const rearPlane = part('RearWing_Main', 'rear_wing_main', c, [0, yPillar, rw.height], rearWing)
  rearFlaps.forEach((v, i) => {
    c = new MeshBuilder()
    c.loft([airfoilRing(-rearHalf, v), airfoilRing(rearHalf, v)], z('rearWingFlaps'), z('rearWingFlaps'), z('rearWingFlaps'))
    part(`RearWing_Flap_${i + 1}`, 'rear_wing_flap', c, [0, v.le[0], v.le[1]], rearPlane, { index: i + 1 })
  })
  const zTop = Math.max(rearMain.top[1], ...rearFlaps.map((v) => Math.max(v.te[1], v.top[1]))) + 0.04
  const yStart = rearLe[0] - 0.03, yRearEnd = Math.max(rearLe[0] - 0.03 + rw.endplateLength, prev.te[0] + 0.02)
  for (const [s, side] of [[1, 'L'], [-1, 'R']] as const) {
    c = new MeshBuilder()
    c.plate(s * (rearHalf + 0.0125), 0.025, [[yStart, 0.30], [yRearEnd, 0.30], [yRearEnd, zTop], [yStart, zTop - 0.03]], z('rearWingEndplates'))
    part(`RearWing_Endplate_${side}`, 'rear_wing_endplate', c, [s * (rearHalf + 0.0125), yPillar, rw.height], rearPlane, { side })
  }
  if (rw.beamWing) {
    c = new MeshBuilder()
    const bw = airfoil([yR + 0.26, 0.40], 0.24, 10)
    c.loft([airfoilRing(-rearHalf, bw), airfoilRing(rearHalf, bw)], z('rearWingBeam'), z('rearWingBeam'), z('rearWingBeam'))
    part('RearWing_Beam', 'rear_wing_beam', c, [0, yR + 0.3, 0.41], rearWing)
  }

  // --- Engine cover, shark fin, roll hoop ---------------------------------------------
  const ec = p.engineCover
  const y0 = 0.5, y3 = yR + 0.15
  const coverSections = [
    [y0, 0.36 * sw, 0.12, ec.height], [lerp(y0, y3, 0.3), 0.30 * sw, 0.14, ec.height - 0.12],
    [lerp(y0, y3, 0.65), 0.20, 0.16, ec.height - 0.28], [y3, 0.11, 0.18, 0.42],
  ] as const
  const coverTop = (y: number) => {
    for (let i = 0; i + 1 < coverSections.length; i++) {
      const a = coverSections[i], b = coverSections[i + 1]
      if (y >= a[0] && y <= b[0]) return lerp(a[3], b[3], (y - a[0]) / (b[0] - a[0]))
    }
    return 0.42
  }
  c = new MeshBuilder()
  c.loft(coverSections.map(([y, hw, zb, zt]) => oct(y, hw, zb, zt)), z('engineCover'), 'carbon', 'carbon')
  const cover = part('EngineCover', 'engine_cover', c, [0, 0.55, 0.45], monocoque)
  if (ec.fin) {
    const ya = coverSections[1][0], yb = y3 - 0.1
    c = new MeshBuilder()
    c.plate(0, 0.012, [[ya, coverTop(ya) - 0.02], [yb, coverTop(yb) - 0.02], [yb, coverTop(yb) + 0.22], [ya + 0.15, coverTop(ya) + 0.06]], z('engineFin'))
    part('EngineFin', 'engine_fin', c, [0, ya, coverTop(ya)], cover)
  }

  const ab = p.airbox, zbA = 0.58 * sh
  const airboxSections = ab.style === 'airbox'
    ? [[0.12, 0.10, ab.height], [0.30, 0.14, ab.height - 0.01], [0.56, 0.16, ab.height - 0.10]]
    : [[0.20, 0.05, ab.height], [0.34, 0.07, ab.height - 0.02], [0.56, 0.10, ab.height - 0.12]]
  c = new MeshBuilder()
  c.loft(airboxSections.map(([y, hw, zt]) => oct(y, hw, zbA, zt)), z('airbox'), ab.style === 'airbox' ? 'dark' : z('airbox'), z('airbox'))
  part('RollHoop', 'roll_hoop', c, [0, 0.3, zbA], monocoque)

  // --- Sidepods -----------------------------------------------------------------------
  const sp = p.sidepods
  const xiAt = (y: number) => (y <= mono[mono.length - 1][0] ? monoAt(y).hw * 0.8 : 0.2)
  for (const [s, side] of [[1, 'L'], [-1, 'R']] as const) {
    const ring = (y: number, xo: number, zb: number, zt: number, xi = xiAt(y)): V3[] => {
      const ch = Math.min(0.12, (xo - xi) * 0.4, (zt - zb) * 0.4)
      const pts: [number, number][] = [[xi, zb], [xo - 0.04, zb], [xo, zb + 0.04], [xo, zt - ch], [xo - ch, zt], [xi, zt]]
      return pts.map(([x, zz]) => [s * x, y, zz] as V3)
    }
    const W = sp.width, H = sp.height, yf = sp.frontY, yr = sp.rearY
    c = new MeshBuilder()
    c.loft([
      ring(yf, W - 0.02, 0.08 + sp.undercut * 0.14, H - 0.02),
      ring(yf + 0.2, W, 0.07 + sp.undercut * 0.10, H),
      ring(lerp(yf, yr, 0.55), W - 0.05, 0.07, H - 0.03),
      ring(yr - 0.4, 0.30 + (W - 0.30) * 0.5, 0.09, H * 0.73),
      ring(yr, 0.28, 0.12, 0.25, 0.2),
    ], (seg) => (seg === 3 || seg === 4 ? z('sidepodTops') : z('sidepods')), 'dark', 'carbon')
    part(`Sidepod_${side}`, 'sidepod', c, [s * 0.3, 0.2, 0.27], monocoque, { side })
  }

  // --- Floor and diffuser -------------------------------------------------------------
  const fl = p.floor, th = 0.02
  const floorRing = (y: number, hw: number, zz: number): V3[] => [[-hw, y, zz], [hw, y, zz], [hw, y, zz + th], [-hw, y, zz + th]]
  c = new MeshBuilder()
  c.loft([floorRing(-0.75, 0.25, 0.03), floorRing(-0.45, fl.width, 0.03), floorRing(yR - 0.5, fl.width, 0.03),
    floorRing(yR - 0.25, fl.width * 0.7, 0.03), floorRing(yR - 0.1, 0.5, 0.03)], z('floor'), z('floor'), z('floor'))
  const floor = part('Floor', 'floor', c, [0, 0.4, 0.04], monocoque)
  c = new MeshBuilder()
  c.loft([floorRing(yR - 0.1, 0.5, 0.03), floorRing(yR + 0.05, 0.5, 0.045), floorRing(yR + 0.35, 0.5, fl.diffuserHeight)],
    z('floor'), z('floor'), z('floor'))
  part('Diffuser', 'diffuser', c, [0, yR - 0.1, 0.04], floor)

  // --- Deflectors and mirrors ---------------------------------------------------------
  for (const [s, side] of [[1, 'L'], [-1, 'R']] as const) {
    if (p.options.deflectors) {
      c = new MeshBuilder()
      const xi = monoAt(-1.0).hw * 0.9, xd = 0.46
      c.beam([s * xi, -1.0, 0.2], [s * xd, -1.0, 0.2], 0.02, 0.02, 'carbon')
      c.plate(s * xd, 0.015, [[-1.3, 0.06], [-0.8, 0.06], [-0.8, 0.34], [-1.12, 0.3]], z('deflectors'))
      part(`Deflector_${side}`, 'deflector', c, [s * xi, -1.0, 0.2], monocoque, { side })
    }
    if (p.options.mirrors) {
      const sm = monoAt(-0.52)
      const foot: V3 = [s * sm.hw * 0.75, -0.52, sm.zt - 0.03]
      c = new MeshBuilder()
      c.beam(foot, [s * (sm.hw * 0.75 + 0.16), -0.56, sm.zt + 0.05], 0.015, 0.015, 'carbon')
      c.box([s * (sm.hw * 0.75 + 0.19), -0.56, sm.zt + 0.06], [0.11, 0.03, 0.05], z('mirrors'))
      part(`Mirror_${side}`, 'mirror', c, foot, monocoque, { side })
    }
  }

  // --- Suspension and wheels ----------------------------------------------------------
  for (const axle of p.axles) {
    for (const [s, side] of [[1, 'L'], [-1, 'R']] as const) {
      corner(axle, s, side)
    }
  }

  function corner(e: Axle, s: number, side: string) {
    const r = e.radius, y = e.y, id = `${e.id}_${side}`
    const xIn = s * 0.12, xOut = s * (e.track / 2 - e.width / 2 + 0.02)
    const front = e.y < 0
    const carrier = front ? monocoque : gearbox
    const susp = part(`Suspension_${id}`, 'suspension', null, [xIn, y, 0.31], carrier, { axle: e.id, side })
    for (const [name, zi, zo] of [['Lower', 0.22, r - 0.11], ['Upper', 0.40, r + 0.11]] as const) {
      c = new MeshBuilder()
      c.beam([xIn, y - 0.22, zi], [xOut, y, zo], 0.028, 0.017, 'suspension')
      c.beam([xIn, y + 0.22, zi], [xOut, y, zo], 0.028, 0.017, 'suspension')
      part(`Wishbone_${name}_${id}`, 'wishbone', c, [xIn, y, zi], susp, { axle: e.id, side })
    }
    c = new MeshBuilder()
    c.beam([s * 0.14, y + 0.05, 0.46], [xOut * 0.97, y + 0.02, r - 0.09], 0.022, 0.022, 'suspension')
    part(`Pushrod_${id}`, 'pushrod', c, [s * 0.14, y + 0.05, 0.46], susp, { axle: e.id, side })
    c = new MeshBuilder()
    const xU = xOut + s * 0.02
    c.box([xU, y, r], [0.04, 0.09, 0.26], 'suspension')
    const upright = part(`Upright_${id}`, 'upright', c, [xU, y, r], susp, { axle: e.id, side, steer: e.steer })

    // Wheel: origin on the axle, rotation around X.
    const nSeg = Math.max(8, Math.round(p.options.wheelSegments))
    const cx = s * e.track / 2, hw = e.width / 2, rr = r * 0.6, inset = 0.035
    const ct: V3 = [cx, y, r]
    const ring = (x: number, rad: number): V3[] => Array.from({ length: nSeg }, (_, i) =>
      [cx + x, y + rad * Math.cos((2 * Math.PI * i) / nSeg), r + rad * Math.sin((2 * Math.PI * i) / nSeg)] as V3)
    c = new MeshBuilder()
    c.loft([ring(hw, rr), ring(hw, r), ring(-hw, r), ring(-hw, rr)], 'tyre', null, null, { inside: ct })
    for (const [x, sg] of [[hw, -1], [-hw, 1]]) {
      c.loft([ring(x, rr), ring(x + sg * inset, rr)], z('rims'), null, null, { inside: ct, flip: true })
      c.face(ring(x + sg * inset, rr), z('rims'), ct)
    }
    part(`Wheel_${id}`, 'wheel', c, ct, upright, {
      axle: e.id, side, radius: r, width: e.width, steer: e.steer, driven: e.driven,
    })
  }

  const axleYs = p.axles.map((a) => a.y)
  root.userData = {
    format: p.format, name: p.name,
    wheelbase_m: +(Math.max(...axleYs) - Math.min(...axleYs)).toFixed(3),
    axles: p.axles.map((a) => a.id), front: '+Z', left: '+X',
    params_json: JSON.stringify(p),
  }
  return { root, triangles, parts }
}

/** Overall dimensions (m) in the Three.js frame. */
export function dimensions(root: THREE.Object3D) {
  const b = new THREE.Box3().setFromObject(root)
  const t = b.getSize(new THREE.Vector3())
  return { length: t.z, width: t.x, height: t.y }
}
