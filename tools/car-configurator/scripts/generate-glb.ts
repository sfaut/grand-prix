// Generates a .glb from a JSON parameter file, without a browser.
// Usage: npm run glb -- cars/prototype-01.json output.glb
import { readFileSync, writeFileSync } from 'node:fs'

// GLTFExporter uses FileReader, which Node lacks: a minimal version is enough.
class NodeFileReader {
  result: unknown = null
  onloadend: (() => void) | null = null
  readAsArrayBuffer(b: Blob) { b.arrayBuffer().then((r) => { this.result = r; this.onloadend?.() }) }
  readAsDataURL(b: Blob) {
    b.arrayBuffer().then((r) => {
      this.result = `data:${b.type || 'application/octet-stream'};base64,` + Buffer.from(r).toString('base64')
      this.onloadend?.()
    })
  }
}
;(globalThis as any).FileReader = NodeFileReader

const { generate, dimensions } = await import('../src/model/generator')
const { normalize } = await import('../src/model/parameters')
const { exportGlb } = await import('../src/model/export')

const [input, output = 'single-seater.glb'] = process.argv.slice(2)
const params = normalize(input ? JSON.parse(readFileSync(input, 'utf8')) : {})
const { root, triangles, parts } = generate(params)
root.updateMatrixWorld(true)
const d = dimensions(root)
writeFileSync(output, Buffer.from(await exportGlb(root)))
console.log(`${output}: ${parts} parts, ${triangles} triangles, ` +
  `${d.length.toFixed(2)} x ${d.width.toFixed(2)} x ${d.height.toFixed(2)} m`)
