import * as THREE from 'three'
import type { Slot } from './parameters'

// "Car" coordinates used for modelling:
//   x = lateral (+ = driver's left), y = longitudinal (- = front), z = up.
// Conversion to Three.js / glTF / Godot (Y up, front towards +Z): (x, z, -y).
export type V3 = [number, number, number]

export const toThree = (p: V3) => new THREE.Vector3(p[0], p[2], -p[1])

const sub = (a: V3, b: V3): V3 => [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
const dot = (a: V3, b: V3) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
const centroid = (pts: V3[]): V3 => {
  const c: V3 = [0, 0, 0]
  for (const p of pts) { c[0] += p[0]; c[1] += p[1]; c[2] += p[2] }
  return [c[0] / pts.length, c[1] / pts.length, c[2] / pts.length]
}
// Polygon normal (Newell's method).
const normal = (pts: V3[]): V3 => {
  const n: V3 = [0, 0, 0]
  for (let i = 0; i < pts.length; i++) {
    const a = pts[i], b = pts[(i + 1) % pts.length]
    n[0] += (a[1] - b[1]) * (a[2] + b[2])
    n[1] += (a[2] - b[2]) * (a[0] + b[0])
    n[2] += (a[0] - b[0]) * (a[1] + b[1])
  }
  return n
}

interface Face { pts: V3[]; slot: Slot }

export interface LoftOptions {
  /** Point inside the volume: faces are oriented away from it. */
  inside?: V3
  /** Flips the orientation (cavities, e.g. the hollow of a rim). */
  flip?: boolean
}

/** Accumulates outward-facing polygonal faces, per color slot. */
export class MeshBuilder {
  faces: Face[] = []

  face(pts: V3[], slot: Slot, reference: V3, flip = false) {
    const n = normal(pts)
    let reversed = dot(n, sub(centroid(pts), reference)) < 0
    if (flip) reversed = !reversed
    this.faces.push({ pts: reversed ? [...pts].reverse() : pts, slot })
  }

  /** Joins rings of points of the same size; slot may depend on the segment. */
  loft(rings: V3[][], slot: Slot | ((seg: number) => Slot),
    start: Slot | null, end: Slot | null, o: LoftOptions = {}) {
    const n = rings[0].length
    const sl = typeof slot === 'function' ? slot : () => slot
    const global = o.inside ?? centroid(rings.flat())
    for (let i = 0; i + 1 < rings.length; i++) {
      const a = rings[i], b = rings[i + 1]
      const ref = o.inside ?? centroid([...a, ...b])
      for (let j = 0; j < n; j++) {
        const k = (j + 1) % n
        this.face([a[j], a[k], b[k], b[j]], sl(j), ref, o.flip)
      }
    }
    if (start) this.face(rings[0], start, global, o.flip)
    if (end) this.face(rings[rings.length - 1], end, global, o.flip)
  }

  box(c: V3, t: V3, slot: Slot) {
    const [sx, sy, sz] = [t[0] / 2, t[1] / 2, t[2] / 2]
    const ring = (y: number): V3[] => [
      [c[0] - sx, y, c[2] - sz], [c[0] + sx, y, c[2] - sz],
      [c[0] + sx, y, c[2] + sz], [c[0] - sx, y, c[2] + sz]]
    this.loft([ring(c[1] - sy), ring(c[1] + sy)], slot, slot, slot)
  }

  /** Beam with a rectangular cross-section between two points. */
  beam(p1: V3, p2: V3, w: number, h: number, slot: Slot) {
    const a = new THREE.Vector3(...p1), b = new THREE.Vector3(...p2)
    const d = b.clone().sub(a).normalize()
    let up = Math.abs(d.z) < 0.9 ? new THREE.Vector3(0, 0, 1) : new THREE.Vector3(1, 0, 0)
    const side = d.clone().cross(up).normalize()
    up = side.clone().cross(d).normalize()
    const ring = (p: THREE.Vector3): V3[] => [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([u, v]) => {
      const q = p.clone().addScaledVector(side, u * w / 2).addScaledVector(up, v * h / 2)
      return [q.x, q.y, q.z] as V3
    })
    this.loft([ring(a), ring(b)], slot, slot, slot)
  }

  /** Plate: polygon in the Y-Z plane, extruded on both sides of x. */
  plate(x: number, thickness: number, poly: [number, number][], slot: Slot) {
    const ring = (xx: number): V3[] => poly.map(([y, z]) => [xx, y, z])
    this.loft([ring(x - thickness / 2), ring(x + thickness / 2)], slot, slot, slot)
  }

  get triangles() { return this.faces.reduce((s, f) => s + f.pts.length - 2, 0) }

  /** Non-indexed geometry (flat facets), one group per slot. */
  geometry(origin: V3): { geometry: THREE.BufferGeometry; slots: Slot[] } {
    const pos: number[] = []
    const g = new THREE.BufferGeometry()
    const bySlot = new Map<Slot, Face[]>()
    for (const f of this.faces) {
      if (!bySlot.has(f.slot)) bySlot.set(f.slot, [])
      bySlot.get(f.slot)!.push(f)
    }
    let start = 0
    for (const [slot, faces] of bySlot) {
      for (const f of faces) {
        const p = f.pts.map((q) => toThree(sub(q, origin)))
        for (let i = 1; i + 1 < p.length; i++) {
          for (const v of [p[0], p[i], p[i + 1]]) pos.push(v.x, v.y, v.z)
        }
      }
      const count = pos.length / 3 - start
      g.addGroup(start, count, [...bySlot.keys()].indexOf(slot))
      start += count
    }
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3))
    g.computeVertexNormals()
    return { geometry: g, slots: [...bySlot.keys()] }
  }
}
