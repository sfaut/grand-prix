# Bilan de l'exploration « Grand Prix » — partie 3 : rubrique 5 (fichiers produits, suite)

### `configurateur/modeles/six-roues.json`

6916 octets.

```json
{
  "format": 2,
  "name": "Six roues (exemple)",
  "axles": [
    {
      "id": "F",
      "y": -1.85,
      "track": 1.4,
      "radius": 0.21,
      "width": 0.24,
      "steer": true,
      "driven": false
    },
    {
      "id": "F2",
      "y": -1.3,
      "track": 1.4,
      "radius": 0.21,
      "width": 0.24,
      "steer": true,
      "driven": false
    },
    {
      "id": "R",
      "y": 1.8,
      "track": 1.56,
      "radius": 0.345,
      "width": 0.4,
      "steer": false,
      "driven": true
    }
  ],
  "chassis": {
    "width": 0.38,
    "height": 0.64
  },
  "nose": {
    "length": 1.36,
    "tipHeight": 0.18,
    "tipWidth": 0.08,
    "coneLength": 0.3
  },
  "frontWing": {
    "span": 1.5,
    "chord": 0.36,
    "height": 0.07,
    "flaps": 1,
    "flapAngle": 18,
    "endplateHeight": 0.26
  },
  "rearWing": {
    "height": 0.78,
    "span": 0.98,
    "chord": 0.28,
    "flaps": 1,
    "flapAngle": 14,
    "endplateLength": 0.56,
    "beamWing": true
  },
  "sidepods": {
    "width": 0.76,
    "height": 0.48,
    "frontY": -0.45,
    "rearY": 1.5,
    "undercut": 0.2
  },
  "engineCover": {
    "height": 0.86,
    "fin": false
  },
  "airbox": {
    "height": 0.98,
    "style": "airbox"
  },
  "floor": {
    "width": 0.72,
    "diffuserHeight": 0.17
  },
  "options": {
    "mirrors": true,
    "deflectors": false,
    "driver": true,
    "wheelSegments": 14
  },
  "palette": {
    "name": "Glacier",
    "colors": {
      "carbon": "#1b1c1f",
      "rim": "#8c9096",
      "tyre": "#101010",
      "suspension": "#2c2e33",
      "visor": "#11161d",
      "dark": "#08090a",
      "primary": "#eef1f5",
      "secondary": "#3fa9f5",
      "accent": "#0d2a4a",
      "helmet": "#3fa9f5"
    }
  },
  "livery": {
    "monocoque": "primary",
    "noseBody": "primary",
    "noseCone": "secondary",
    "frontWingMain": "secondary",
    "frontWingFlaps": "secondary",
    "frontWingEndplates": "primary",
    "rearWingMain": "secondary",
    "rearWingFlaps": "secondary",
    "rearWingEndplates": "primary",
    "rearWingBeam": "carbon",
    "sidepods": "primary",
    "sidepodTops": "accent",
    "engineCover": "primary",
    "engineFin": "secondary",
    "airbox": "secondary",
    "mirrors": "primary",
    "deflectors": "carbon",
    "floor": "carbon",
    "helmet": "helmet",
    "helmetStripe": "secondary",
    "rims": "rim"
  },
  "breakage": {
    "monocoque": {
      "breakable": false,
      "detachable": false,
      "health": 1000,
      "mass_kg": 60,
      "aero_loss": 0,
      "debris": 0
    },
    "cockpit": {
      "breakable": false,
      "detachable": false,
      "health": 1000,
      "mass_kg": 1,
      "aero_loss": 0,
      "debris": 0
    },
    "driver": {
      "breakable": false,
      "detachable": false,
      "health": 1000,
      "mass_kg": 5,
      "aero_loss": 0,
      "debris": 0
    },
    "mirror": {
      "breakable": true,
      "detachable": true,
      "health": 10,
      "mass_kg": 0.5,
      "aero_loss": 0,
      "debris": 2
    },
    "deflector": {
      "breakable": true,
      "detachable": true,
      "health": 25,
      "mass_kg": 1.5,
      "aero_loss": 0.03,
      "debris": 3
    },
    "nose": {
      "breakable": true,
      "detachable": true,
      "health": 120,
      "mass_kg": 6,
      "aero_loss": 0.05,
      "debris": 4
    },
    "nose_cone": {
      "breakable": true,
      "detachable": true,
      "health": 40,
      "mass_kg": 2,
      "aero_loss": 0.01,
      "debris": 4
    },
    "front_wing": {
      "breakable": true,
      "detachable": true,
      "health": 80,
      "mass_kg": 2,
      "aero_loss": 0.05,
      "debris": 2
    },
    "front_wing_main": {
      "breakable": true,
      "detachable": true,
      "health": 50,
      "mass_kg": 2.5,
      "aero_loss": 0.12,
      "debris": 4
    },
    "front_wing_flap": {
      "breakable": true,
      "detachable": true,
      "health": 20,
      "mass_kg": 0.8,
      "aero_loss": 0.04,
      "debris": 2
    },
    "front_wing_endplate": {
      "breakable": true,
      "detachable": true,
      "health": 15,
      "mass_kg": 0.6,
      "aero_loss": 0.02,
      "debris": 2
    },
    "sidepod": {
      "breakable": true,
      "detachable": true,
      "health": 90,
      "mass_kg": 10,
      "aero_loss": 0.02,
      "debris": 5
    },
    "roll_hoop": {
      "breakable": false,
      "detachable": false,
      "health": 500,
      "mass_kg": 4,
      "aero_loss": 0,
      "debris": 0
    },
    "engine_cover": {
      "breakable": true,
      "detachable": true,
      "health": 60,
      "mass_kg": 6,
      "aero_loss": 0.02,
      "debris": 4
    },
    "engine_fin": {
      "breakable": true,
      "detachable": true,
      "health": 15,
      "mass_kg": 0.5,
      "aero_loss": 0,
      "debris": 2
    },
    "floor": {
      "breakable": true,
      "detachable": false,
      "health": 200,
      "mass_kg": 14,
      "aero_loss": 0.15,
      "debris": 6
    },
    "diffuser": {
      "breakable": true,
      "detachable": true,
      "health": 60,
      "mass_kg": 4,
      "aero_loss": 0.12,
      "debris": 4
    },
    "gearbox": {
      "breakable": false,
      "detachable": false,
      "health": 400,
      "mass_kg": 40,
      "aero_loss": 0,
      "debris": 0
    },
    "rear_wing": {
      "breakable": true,
      "detachable": true,
      "health": 100,
      "mass_kg": 3,
      "aero_loss": 0.1,
      "debris": 3
    },
    "rear_wing_main": {
      "breakable": true,
      "detachable": true,
      "health": 60,
      "mass_kg": 3,
      "aero_loss": 0.15,
      "debris": 4
    },
    "rear_wing_flap": {
      "breakable": true,
      "detachable": true,
      "health": 30,
      "mass_kg": 1,
      "aero_loss": 0.06,
      "debris": 2
    },
    "rear_wing_endplate": {
      "breakable": true,
      "detachable": true,
      "health": 25,
      "mass_kg": 1.2,
      "aero_loss": 0.03,
      "debris": 2
    },
    "rear_wing_beam": {
      "breakable": true,
      "detachable": true,
      "health": 30,
      "mass_kg": 1,
      "aero_loss": 0.03,
      "debris": 2
    },
    "suspension": {
      "breakable": true,
      "detachable": true,
      "health": 150,
      "mass_kg": 0,
      "aero_loss": 0,
      "debris": 0
    },
    "wishbone": {
      "breakable": true,
      "detachable": true,
      "health": 60,
      "mass_kg": 1.5,
      "aero_loss": 0,
      "debris": 2
    },
    "pushrod": {
      "breakable": true,
      "detachable": true,
      "health": 40,
      "mass_kg": 0.6,
      "aero_loss": 0,
      "debris": 1
    },
    "upright": {
      "breakable": true,
      "detachable": true,
      "health": 120,
      "mass_kg": 3,
      "aero_loss": 0,
      "debris": 1
    },
    "wheel": {
      "breakable": false,
      "detachable": true,
      "health": 200,
      "mass_kg": 12,
      "aero_loss": 0,
      "debris": 0
    }
  }
}
```

### `configurateur/outils/generer-glb.ts`

1402 octets.

```ts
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
```

### `configurateur/outils/rendus.mjs`

1759 octets.

```js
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
```

---

*Fin de la partie 3 sur 7. Il reste des parties : la rubrique 5 continue en partie 4.*
