import type * as THREE from 'three'
import { GLTFExporter } from 'three/examples/jsm/exporters/GLTFExporter.js'

/** Exporte la voiture en .glb (binaire). Les userData deviennent des "extras" glTF. */
export function exporterGlb(racine: THREE.Object3D): Promise<ArrayBuffer> {
  return new Promise((ok, ko) => {
    new GLTFExporter().parse(racine, (r) => ok(r as ArrayBuffer), ko, { binary: true, onlyVisible: false })
  })
}
