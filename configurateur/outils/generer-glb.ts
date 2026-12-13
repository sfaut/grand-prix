// Génère un .glb depuis un fichier de paramètres JSON, sans navigateur.
// Usage : npm run glb -- modeles/prototype-01.json sortie.glb
import { readFileSync, writeFileSync } from 'node:fs'

// GLTFExporter utilise FileReader, absent de Node : petite version suffisante.
class FileReaderNode {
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
;(globalThis as any).FileReader = FileReaderNode

const { generer, dimensions } = await import('../src/modele/generateur')
const { normaliser } = await import('../src/modele/parametres')
const { exporterGlb } = await import('../src/modele/export')

const [entree, sortie = 'monoplace.glb'] = process.argv.slice(2)
const params = normaliser(entree ? JSON.parse(readFileSync(entree, 'utf8')) : {})
const { racine, triangles, pieces } = generer(params)
racine.updateMatrixWorld(true)
const d = dimensions(racine)
writeFileSync(sortie, Buffer.from(await exporterGlb(racine)))
console.log(`${sortie} : ${pieces} pièces, ${triangles} triangles, ` +
  `${d.longueur.toFixed(2)} x ${d.largeur.toFixed(2)} x ${d.hauteur.toFixed(2)} m`)
