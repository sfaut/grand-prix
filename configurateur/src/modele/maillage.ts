import * as THREE from 'three'
import type { Emplacement } from './parametres'

// Coordonnées "voiture" utilisées pour modéliser :
//   x = latéral (+ = gauche du pilote), y = longitudinal (- = avant), z = haut.
// Conversion vers Three.js / glTF / Godot (Y haut, avant vers +Z) : (x, z, -y).
export type V3 = [number, number, number]

export const versThree = (p: V3) => new THREE.Vector3(p[0], p[2], -p[1])

const sub = (a: V3, b: V3): V3 => [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
const dot = (a: V3, b: V3) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
const centre = (pts: V3[]): V3 => {
  const c: V3 = [0, 0, 0]
  for (const p of pts) { c[0] += p[0]; c[1] += p[1]; c[2] += p[2] }
  return [c[0] / pts.length, c[1] / pts.length, c[2] / pts.length]
}
// Normale d'un polygone (méthode de Newell).
const normale = (pts: V3[]): V3 => {
  const n: V3 = [0, 0, 0]
  for (let i = 0; i < pts.length; i++) {
    const a = pts[i], b = pts[(i + 1) % pts.length]
    n[0] += (a[1] - b[1]) * (a[2] + b[2])
    n[1] += (a[2] - b[2]) * (a[0] + b[0])
    n[2] += (a[0] - b[0]) * (a[1] + b[1])
  }
  return n
}

interface Face { pts: V3[]; slot: Emplacement }

export interface OptionsLoft {
  /** Point intérieur au volume : les faces sont orientées à l'opposé. */
  interieur?: V3
  /** Inverse l'orientation (cavités, ex. creux de jante). */
  inverser?: boolean
}

/** Accumule des faces polygonales orientées vers l'extérieur, par emplacement de couleur. */
export class Constructeur {
  faces: Face[] = []

  face(pts: V3[], slot: Emplacement, reference: V3, inverser = false) {
    const n = normale(pts)
    let sens = dot(n, sub(centre(pts), reference)) < 0
    if (inverser) sens = !sens
    this.faces.push({ pts: sens ? [...pts].reverse() : pts, slot })
  }

  /** Relie des anneaux de points de même taille ; slot peut dépendre du segment. */
  loft(anneaux: V3[][], slot: Emplacement | ((seg: number) => Emplacement),
    debut: Emplacement | null, fin: Emplacement | null, o: OptionsLoft = {}) {
    const n = anneaux[0].length
    const sl = typeof slot === 'function' ? slot : () => slot
    const global = o.interieur ?? centre(anneaux.flat())
    for (let i = 0; i + 1 < anneaux.length; i++) {
      const a = anneaux[i], b = anneaux[i + 1]
      const ref = o.interieur ?? centre([...a, ...b])
      for (let j = 0; j < n; j++) {
        const k = (j + 1) % n
        this.face([a[j], a[k], b[k], b[j]], sl(j), ref, o.inverser)
      }
    }
    if (debut) this.face(anneaux[0], debut, global, o.inverser)
    if (fin) this.face(anneaux[anneaux.length - 1], fin, global, o.inverser)
  }

  boite(c: V3, t: V3, slot: Emplacement) {
    const [sx, sy, sz] = [t[0] / 2, t[1] / 2, t[2] / 2]
    const anneau = (y: number): V3[] => [
      [c[0] - sx, y, c[2] - sz], [c[0] + sx, y, c[2] - sz],
      [c[0] + sx, y, c[2] + sz], [c[0] - sx, y, c[2] + sz]]
    this.loft([anneau(c[1] - sy), anneau(c[1] + sy)], slot, slot, slot)
  }

  /** Poutre de section rectangulaire entre deux points. */
  poutre(p1: V3, p2: V3, l: number, h: number, slot: Emplacement) {
    const a = new THREE.Vector3(...p1), b = new THREE.Vector3(...p2)
    const d = b.clone().sub(a).normalize()
    let haut = Math.abs(d.z) < 0.9 ? new THREE.Vector3(0, 0, 1) : new THREE.Vector3(1, 0, 0)
    const cote = d.clone().cross(haut).normalize()
    haut = cote.clone().cross(d).normalize()
    const anneau = (p: THREE.Vector3): V3[] => [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([u, v]) => {
      const q = p.clone().addScaledVector(cote, u * l / 2).addScaledVector(haut, v * h / 2)
      return [q.x, q.y, q.z] as V3
    })
    this.loft([anneau(a), anneau(b)], slot, slot, slot)
  }

  /** Plaque : polygone dans le plan Y-Z, extrudé de part et d'autre de x. */
  plaque(x: number, epaisseur: number, poly: [number, number][], slot: Emplacement) {
    const anneau = (xx: number): V3[] => poly.map(([y, z]) => [xx, y, z])
    this.loft([anneau(x - epaisseur / 2), anneau(x + epaisseur / 2)], slot, slot, slot)
  }

  get triangles() { return this.faces.reduce((s, f) => s + f.pts.length - 2, 0) }

  /** Géométrie non indexée (facettes plates), un groupe par emplacement. */
  geometrie(origine: V3): { geometrie: THREE.BufferGeometry; slots: Emplacement[] } {
    const pos: number[] = []
    const g = new THREE.BufferGeometry()
    const parSlot = new Map<Emplacement, Face[]>()
    for (const f of this.faces) {
      if (!parSlot.has(f.slot)) parSlot.set(f.slot, [])
      parSlot.get(f.slot)!.push(f)
    }
    let debut = 0
    for (const [slot, faces] of parSlot) {
      for (const f of faces) {
        const p = f.pts.map((q) => versThree(sub(q, origine)))
        for (let i = 1; i + 1 < p.length; i++) {
          for (const v of [p[0], p[i], p[i + 1]]) pos.push(v.x, v.y, v.z)
        }
      }
      const compte = pos.length / 3 - debut
      g.addGroup(debut, compte, [...parSlot.keys()].indexOf(slot))
      debut += compte
    }
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3))
    g.computeVertexNormals()
    return { geometrie: g, slots: [...parSlot.keys()] }
  }
}
