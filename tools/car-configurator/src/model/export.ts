import type * as THREE from 'three'
import { GLTFExporter } from 'three/examples/jsm/exporters/GLTFExporter.js'

/** Exports the car as a binary .glb. userData becomes glTF "extras". */
export function exportGlb(root: THREE.Object3D): Promise<ArrayBuffer> {
  return new Promise((resolve, reject) => {
    new GLTFExporter().parse(root, (r) => resolve(r as ArrayBuffer), reject, { binary: true, onlyVisible: false })
  })
}
