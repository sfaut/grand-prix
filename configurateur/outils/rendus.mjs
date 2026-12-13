// Rendus et export automatiques via le configurateur (Chrome sans interface).
// Usage : npm run rendus -- [parametres.json] [dossier-sortie]
// Prérequis : npm run build, et Google Chrome ou Chromium installé
// (chemin modifiable avec la variable CHROME).
import { chromium } from 'playwright-core'
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { resolve } from 'node:path'
import { pathToFileURL } from 'node:url'

const [entree, sortie = 'rendus'] = process.argv.slice(2)
mkdirSync(sortie, { recursive: true })
const navigateur = await chromium.launch({
  executablePath: process.env.CHROME || '/usr/bin/google-chrome',
  args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
})
const page = await navigateur.newPage({ viewport: { width: 1500, height: 900 }, colorScheme: 'light' })
page.on('pageerror', (e) => console.error('Erreur page :', e.message))
await page.goto(pathToFileURL(resolve('dist/index.html')).href)
await page.waitForFunction(() => window.gp)
if (entree) await page.evaluate((p) => window.gp.setParams(p), JSON.parse(readFileSync(entree, 'utf8')))
const attendre = (ms) => page.waitForTimeout(ms)
for (const v of ['trois-quarts', 'arriere', 'cote', 'dessus', 'face']) {
  await page.evaluate((x) => window.gp.vue(x), v)
  await attendre(1200)
  await page.screenshot({ path: `${sortie}/${v}.png` })
}
await page.evaluate(() => { window.gp.vue('trois-quarts'); window.gp.eclater(true) })
await attendre(1800)
await page.screenshot({ path: `${sortie}/eclatee.png` })
const b64 = await page.evaluate(() => window.gp.exportGlbBase64())
writeFileSync(`${sortie}/monoplace.glb`, Buffer.from(b64, 'base64'))
console.log('Rendus et .glb dans', sortie)
await navigateur.close()
