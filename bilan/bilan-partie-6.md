# Bilan de l'exploration « Grand Prix » — partie 6 : rubrique 5 (fichiers produits, suite)

### `configurateur/src/plateforme.ts`

3193 octets.

```ts
// Accès aux capacités de la page publiée (base de données, téléchargements),
// avec repli local quand la page tourne hors de claude.ai (npm run dev, fichier ouvert).

interface Claude { use(nom: string): Promise<any> }
const claude = (): Claude | undefined => (window as any).claude

async function capacite(nom: string, delai = 8000): Promise<any> {
  const c = claude()
  if (!c?.use) return null
  return Promise.race([c.use(nom).catch(() => null), new Promise((ok) => setTimeout(() => ok(null), delai))])
}

export interface Enregistrement<T> { id: string; name: string; updatedAt: string; data: T }

const CLE_LOCALE = 'gp-configurateur:'

/** Collections : "cars" (modèles) et "palettes". */
export class Stockage {
  mode: 'partage' | 'local' = 'local'
  private db: any = null

  async init() {
    this.db = await capacite('db')
    this.mode = this.db ? 'partage' : 'local'
    return this.mode
  }

  private lireLocal<T>(col: string): Enregistrement<T>[] {
    try { return JSON.parse(localStorage.getItem(CLE_LOCALE + col) || '[]') } catch { return [] }
  }
  private ecrireLocal<T>(col: string, l: Enregistrement<T>[]) {
    try { localStorage.setItem(CLE_LOCALE + col, JSON.stringify(l)) } catch { /* stockage indisponible */ }
  }

  async lister<T>(col: string): Promise<Enregistrement<T>[]> {
    if (this.db) {
      const snap = await this.db.collection(col).get()
      return snap.docs.filter((d: any) => d.exists).map((d: any) => {
        const v = d.data()
        return { id: d.id, name: String(v.name ?? d.id), updatedAt: String(v.updatedAt ?? ''), data: v.data as T }
      }).sort((a: any, b: any) => b.updatedAt.localeCompare(a.updatedAt))
    }
    return this.lireLocal<T>(col)
  }

  async enregistrer<T>(col: string, e: Enregistrement<T>) {
    if (this.db) return this.db.doc(`${col}/${e.id}`).set({ name: e.name, updatedAt: e.updatedAt, data: e.data })
    const l = this.lireLocal<T>(col).filter((x) => x.id !== e.id)
    this.ecrireLocal(col, [e, ...l])
  }

  async supprimer(col: string, id: string) {
    if (this.db) return this.db.doc(`${col}/${id}`).delete()
    this.ecrireLocal(col, this.lireLocal(col).filter((x) => x.id !== id))
  }
}

/** Propose un fichier au téléchargement. Renvoie un message d'état. */
export async function telecharger(nom: string, data: Blob | string): Promise<string> {
  const dl = await capacite('downloads', 3000)
  if (dl) {
    try { await dl.save({ filename: nom, data }); return `${nom} enregistré.` } catch (e: any) {
      if (e?.code === 'declined') return 'Téléchargement annulé.'
      if (e?.code !== 'unavailable' && e?.code !== 'not_granted') return `Téléchargement impossible (${e?.code ?? 'erreur'}).`
    }
  }
  if (claude()) return 'Le téléchargement n\'est pas disponible ici : utilisez « Copier le JSON ».'
  const url = URL.createObjectURL(typeof data === 'string' ? new Blob([data]) : data)
  const a = Object.assign(document.createElement('a'), { href: url, download: nom })
  a.click()
  setTimeout(() => URL.revokeObjectURL(url), 2000)
  return `${nom} téléchargé.`
}

export const identifiant = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 6)
```

### `configurateur/src/style.css`

6801 octets.

```css
:root {
  color-scheme: light dark;
  --bg: light-dark(#ffffff, #121416);
  --panel: light-dark(#f4f5f7, #1b1e22);
  --field: light-dark(#ffffff, #23272c);
  --ink: light-dark(#121416, #eef0f2);
  --ink2: light-dark(#5b6168, #9aa1a9);
  --line: light-dark(#dde0e4, #2f343a);
  --accent: light-dark(#d93a1e, #ff6a45);
  --accent-ink: #ffffff;
  --accent-soft: light-dark(#fde6e0, #3a211b);
  --sky: light-dark(#c9d3dd, #2a2f36);
}
:root[data-theme=light] { color-scheme: light }
:root[data-theme=dark] { color-scheme: dark }
* { box-sizing: border-box; min-width: 0 }
html, body { height: 100% }
body { margin: 0; background: var(--bg); color: var(--ink); font: 16px/1.5 Inter, system-ui, sans-serif; overflow-x: clip }
#app { height: 100% }
.app { display: grid; grid-template-rows: auto minmax(0, 1fr); height: 100dvh }
header { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 10px 20px; padding: 12px 18px; border-bottom: 1px solid var(--line) }
.titre { display: flex; flex-wrap: wrap; align-items: baseline; gap: 4px 14px }
h1 { font: 700 26px/1.05 'Chakra Petch', system-ui, sans-serif; margin: 0; letter-spacing: 0.01em }
.nom-modele { font: 600 16px Inter, system-ui; border: 0; border-bottom: 2px solid var(--accent); background: transparent; color: var(--ink); padding: 2px 0; width: 14em }
.stats { display: flex; flex-wrap: wrap; gap: 4px 16px; font-size: 14px; color: var(--ink2); font-variant-numeric: tabular-nums }
.stats b { color: var(--ink) }
main { display: grid; grid-template-columns: minmax(0, 1fr) 460px; min-height: 0 }
.scene { position: relative; min-height: 0; background: var(--sky) }
.hote { position: absolute; inset: 0 }
.hote canvas { display: block; width: 100%; height: 100%; touch-action: none }
.barre { position: absolute; top: 12px; left: 12px; right: 12px; display: flex; flex-wrap: wrap; justify-content: space-between; gap: 8px; pointer-events: none }
.groupe { display: flex; flex-wrap: wrap; gap: 6px; pointer-events: auto }
.puce, .interrupteur { min-height: 40px; display: inline-flex; align-items: center; gap: 8px; padding: 0 14px; border-radius: 999px; border: 0; background: color-mix(in srgb, var(--bg) 88%, transparent); color: var(--ink); font: 600 14px Inter, system-ui; cursor: pointer; box-shadow: 0 1px 3px #0002 }
.puce:hover { background: var(--bg) }
.interrupteur input { position: absolute; opacity: 0; pointer-events: none }
.interrupteur span { width: 34px; height: 20px; border-radius: 10px; background: var(--line); position: relative; transition: background .2s }
.interrupteur span::after { content: ''; position: absolute; top: 3px; left: 3px; width: 14px; height: 14px; border-radius: 50%; background: #fff; transition: transform .2s }
.interrupteur input:checked + span { background: var(--accent) }
.interrupteur input:checked + span::after { transform: translateX(14px) }
.interrupteur:has(input:focus-visible) { outline: 2px solid var(--accent) }
.fiche { position: absolute; left: 12px; bottom: 12px; width: min(360px, calc(100% - 24px)); background: var(--bg); border-radius: 12px; padding: 12px 14px; box-shadow: 0 4px 18px #0003 }
.fiche-titre { display: flex; justify-content: space-between; align-items: center; font-family: 'Chakra Petch', system-ui; font-size: 18px }
.fiche-type { font-size: 14px; color: var(--ink2) }
.fiche-casse { display: flex; flex-wrap: wrap; gap: 4px 12px; font-size: 13px; margin: 6px 0 10px; font-variant-numeric: tabular-nums }
.remettre { position: absolute; right: 12px; bottom: 12px }
.message { position: absolute; left: 50%; bottom: 16px; transform: translateX(-50%); background: var(--ink); color: var(--bg); padding: 10px 16px; border-radius: 8px; font-size: 14px; max-width: calc(100% - 24px) }
aside { display: grid; grid-template-rows: auto minmax(0, 1fr); border-left: 1px solid var(--line); background: var(--panel); min-height: 0 }
.onglets { display: flex; border-bottom: 1px solid var(--line) }
.onglets button { flex: 1; min-height: 48px; border: 0; background: none; color: var(--ink2); font: 600 15px Inter, system-ui; cursor: pointer; border-bottom: 3px solid transparent }
.onglets button[aria-selected=true] { color: var(--ink); border-bottom-color: var(--accent) }
.contenu { overflow-y: auto; padding: 6px 16px 24px }
details { border-bottom: 1px solid var(--line); padding: 4px 0 10px }
summary { font: 700 16px 'Chakra Petch', system-ui; padding: 10px 0 6px; cursor: pointer }
.ligne { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; margin: 6px 0 }
.bouton { min-height: 40px; display: inline-flex; align-items: center; padding: 0 14px; border-radius: 8px; border: 1px solid var(--line); background: var(--field); color: var(--ink); font: 600 14px Inter, system-ui; cursor: pointer }
.bouton:hover { border-color: var(--ink2) }
.bouton.plein { background: var(--accent); border-color: var(--accent); color: var(--accent-ink) }
.lien { background: none; border: 0; color: var(--ink2); font: inherit; font-size: 14px; cursor: pointer; min-height: 36px; padding: 0 6px }
.lien:hover { color: var(--accent) }
.case { display: flex; align-items: center; gap: 8px; font-size: 14px; min-height: 36px }
.case input { width: 18px; height: 18px; accent-color: var(--accent) }
select, .champ { font: inherit; font-size: 16px; padding: 6px 8px; border: 1px solid var(--line); border-radius: 6px; background: var(--field); color: var(--ink) }
.champ { flex: 1 }
.essieu { border: 1px solid var(--line); border-radius: 8px; padding: 6px 10px; margin: 6px 0 }
.scroll { overflow-x: auto }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px }
@media (max-width: 900px) {
  .app { height: auto; grid-template-rows: auto auto }
  main { grid-template-columns: minmax(0, 1fr) }
  .scene { height: 58vh }
  aside { border-left: 0 }
  .contenu { overflow: visible }
}
@media (prefers-reduced-motion: reduce) { * { transition: none !important } }

.bouton:disabled { opacity: .4; cursor: default }
.bouton.icone { font-size: 20px; padding: 0 12px; min-width: 44px; justify-content: center }
.voile { position: absolute; inset: 0; background: #0006; display: grid; place-items: center; padding: 16px; z-index: 5 }
.dialogue { background: var(--bg); border-radius: 14px; padding: 18px 20px; width: min(440px, 100%); box-shadow: 0 10px 40px #0005; display: grid; gap: 8px }
.dialogue h2 { font: 700 22px/1.1 'Chakra Petch', system-ui; margin: 0 }
.dialogue p { margin: 0 0 6px; color: var(--ink2); font-size: 14px }
.choix { display: grid; gap: 2px; text-align: left; padding: 10px 12px; border: 1px solid var(--line); border-radius: 10px; background: var(--field); color: var(--ink); font: inherit; cursor: pointer }
.choix:hover { border-color: var(--accent) }
.choix span { font-size: 13px; color: var(--ink2) }
```

### `configurateur/src/vue/visionneuse.ts`

7559 octets.

```ts
import * as THREE from 'three'
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js'

export type Vue = 'trois-quarts' | 'arriere' | 'cote' | 'dessus' | 'face'

const VUES: Record<Vue, [number, number, number]> = {
  'trois-quarts': [4.6, 2.4, 5.6],
  arriere: [-4.4, 2.3, -5.8],
  cote: [7.5, 0.6, 0],
  dessus: [0.02, 8.5, 0],
  face: [0, 0.7, 7.5],
}

/** Scène 3D : voiture, sol, caméra orbitale, vue éclatée, sélection de pièce. */
export class Visionneuse {
  renderer: THREE.WebGLRenderer
  scene = new THREE.Scene()
  camera = new THREE.PerspectiveCamera(35, 1, 0.05, 200)
  controls: OrbitControls
  voiture: THREE.Object3D | null = null
  private bases = new Map<THREE.Object3D, THREE.Vector3>()
  private eclatement = 0
  private cible = 0
  private boite = new THREE.Box3()
  private cadre = new THREE.Box3Helper(this.boite, 0xffb000)
  private grille: THREE.GridHelper
  private anim: { de: THREE.Vector3; a: THREE.Vector3; t: number } | null = null
  private masquees = new Set<string>()
  selection: string | null = null
  onSelection: (nom: string | null) => void = () => {}

  constructor(private hote: HTMLElement) {
    this.renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true })
    this.renderer.setPixelRatio(Math.min(devicePixelRatio, 2))
    this.renderer.shadowMap.enabled = true
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap
    hote.appendChild(this.renderer.domElement)

    this.scene.add(new THREE.HemisphereLight(0xdfe8f2, 0x4a4640, 1.4))
    const soleil = new THREE.DirectionalLight(0xffffff, 2.6)
    soleil.position.set(4, 7, 3)
    soleil.castShadow = true
    soleil.shadow.mapSize.set(2048, 2048)
    Object.assign(soleil.shadow.camera, { left: -4, right: 4, top: 4, bottom: -4, near: 1, far: 20 })
    soleil.shadow.bias = -0.0004
    this.scene.add(soleil)

    const sol = new THREE.Mesh(new THREE.PlaneGeometry(60, 60), new THREE.MeshStandardMaterial({ color: 0xa9adb3, roughness: 1 }))
    sol.rotation.x = -Math.PI / 2
    sol.receiveShadow = true
    sol.name = '__sol'
    this.scene.add(sol)
    // Quadrillage au pas de 0,5 m pour juger les proportions.
    this.grille = new THREE.GridHelper(12, 24, 0x5d6066, 0x73767c)
    this.grille.position.y = 0.002
    this.scene.add(this.grille)
    this.cadre.visible = false
    this.scene.add(this.cadre)

    this.controls = new OrbitControls(this.camera, this.renderer.domElement)
    this.controls.enableDamping = true
    this.controls.target.set(0, 0.35, 0)
    this.controls.maxPolarAngle = Math.PI / 2 - 0.02
    this.controls.minDistance = 1.2
    this.controls.maxDistance = 25

    this.ecouterClics()
    new ResizeObserver(() => this.redimensionner()).observe(hote)
    this.redimensionner()
    this.camera.position.copy(new THREE.Vector3(...VUES['trois-quarts']).normalize().multiplyScalar(this.distance()))
    this.renderer.setAnimationLoop(() => this.image())
  }

  setFond(couleur: string) { this.scene.background = new THREE.Color(couleur) }

  setGrille(v: boolean) { this.grille.visible = v }

  setVoiture(v: THREE.Object3D) {
    if (this.voiture) {
      this.scene.remove(this.voiture)
      this.voiture.traverse((o) => { if (o instanceof THREE.Mesh) o.geometry.dispose() })
    }
    this.voiture = v
    this.bases.clear()
    v.traverse((o) => {
      this.bases.set(o, o.position.clone())
      if (o instanceof THREE.Mesh) { o.castShadow = true; o.receiveShadow = true }
      if (this.masquees.has(o.name)) o.visible = false
    })
    this.scene.add(v)
    this.appliquerEclatement()
    if (this.selection && !v.getObjectByName(this.selection)) this.selectionner(null)
    else this.selectionner(this.selection)
  }

  /** 0 = monté, 1 = éclaté. Animé. */
  setEclatement(f: number) { this.cible = f }

  private appliquerEclatement() {
    const f = this.eclatement
    for (const [o, base] of this.bases) {
      if (!o.parent || o === this.voiture || o.parent === this.voiture) continue
      const l = base.length()
      const dir = l > 1e-4 ? base.clone().divideScalar(l) : new THREE.Vector3(0, 1, 0)
      const ecart = Math.min(Math.max(l, 0.2), 0.45)
      o.position.copy(base).addScaledVector(dir, ecart * f)
      if (o.userData.part === 'wheel' || o.userData.part === 'upright') o.position.x += Math.sign(base.x || o.parent.position.x) * 0.25 * f
    }
  }

  /** Distance qui cadre toute la voiture selon le format de la vue. */
  private distance() {
    const t = Math.tan(THREE.MathUtils.degToRad(this.camera.fov / 2))
    return Math.max(3.3 / (t * this.camera.aspect), 1.7 / t) * 1.05
  }

  vue(v: Vue) {
    const a = new THREE.Vector3(...VUES[v]).normalize().multiplyScalar(this.distance()).add(new THREE.Vector3(0, 0.35, 0))
    this.anim = { de: this.camera.position.clone(), a, t: 0 }
    this.controls.target.set(0, 0.35, 0)
  }

  masquer(nom: string, cache: boolean) {
    if (cache) this.masquees.add(nom); else this.masquees.delete(nom)
    const o = this.voiture?.getObjectByName(nom)
    if (o) o.visible = !cache
  }

  toutAfficher() {
    this.masquees.clear()
    this.voiture?.traverse((o) => { o.visible = true })
  }

  get piecesMasquees() { return [...this.masquees] }

  selectionner(nom: string | null) {
    this.selection = nom
    const o = nom ? this.voiture?.getObjectByName(nom) : null
    if (o) { this.encadrer(o); this.cadre.visible = true } else this.cadre.visible = false
    this.onSelection(o ? nom : null)
  }

  /** Encadre la pièce seule, sans les pièces qu'elle porte. */
  private encadrer(o: THREE.Object3D) {
    o.updateWorldMatrix(true, false)
    if (o instanceof THREE.Mesh) {
      o.geometry.computeBoundingBox()
      this.boite.copy(o.geometry.boundingBox!).applyMatrix4(o.matrixWorld)
    } else this.boite.setFromObject(o)
  }

  capture(): string { this.renderer.render(this.scene, this.camera); return this.renderer.domElement.toDataURL('image/png') }

  private ecouterClics() {
    const el = this.renderer.domElement
    let depart: [number, number] | null = null
    el.addEventListener('pointerdown', (e) => { depart = [e.clientX, e.clientY] })
    el.addEventListener('pointerup', (e) => {
      if (!depart || Math.hypot(e.clientX - depart[0], e.clientY - depart[1]) > 5 || !this.voiture) return
      const r = el.getBoundingClientRect()
      const ndc = new THREE.Vector2(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1)
      const ray = new THREE.Raycaster()
      ray.setFromCamera(ndc, this.camera)
      const hit = ray.intersectObject(this.voiture, true).find((h) => h.object.visible)
      this.selectionner(hit ? hit.object.name : null)
    })
  }

  private redimensionner() {
    const w = this.hote.clientWidth, h = this.hote.clientHeight
    if (!w || !h) return
    this.renderer.setSize(w, h, false)
    this.camera.aspect = w / h
    this.camera.updateProjectionMatrix()
  }

  private image() {
    if (Math.abs(this.cible - this.eclatement) > 1e-3) {
      this.eclatement += (this.cible - this.eclatement) * 0.15
      this.appliquerEclatement()
      const sel = this.selection ? this.voiture?.getObjectByName(this.selection) : null
      if (sel && this.cadre.visible) this.encadrer(sel)
    }
    if (this.anim) {
      this.anim.t = Math.min(1, this.anim.t + 0.05)
      const t = 1 - (1 - this.anim.t) ** 3
      this.camera.position.lerpVectors(this.anim.de, this.anim.a, t)
      if (this.anim.t >= 1) this.anim = null
    }
    this.controls.update()
    this.renderer.render(this.scene, this.camera)
  }
}
```

### `configurateur/tsconfig.json`

350 octets.

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "Bundler",
    "strict": true,
    "jsx": "preserve",
    "skipLibCheck": true,
    "noEmit": true,
    "lib": ["ES2022", "DOM", "DOM.Iterable"],
    "types": ["vite/client", "node"]
  },
  "include": ["src/**/*.ts", "src/**/*.vue", "outils/**/*.ts"]
}
```

### `configurateur/vite.config.ts`

332 octets.

```ts
import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import { viteSingleFile } from 'vite-plugin-singlefile'

// Build en un seul fichier HTML (dist/index.html), ouvrable sans serveur.
export default defineConfig({
  base: './',
  plugins: [vue(), viteSingleFile()],
  build: { chunkSizeWarningLimit: 4000 },
})
```

### `archive/LISEZMOI.md`

290 octets.

```markdown
# Archive

Travaux abandonnés, gardés pour mémoire. Rien ici n'est maintenu.

- `generateur-blender/` : générateur Python/Blender de la monoplace (v0.1, 13/12/2026).
  Remplacé le jour même par le [configurateur](../configurateur/), qui est désormais la seule source du modèle 3D.
```

### `archive/generateur-blender/LISEZMOI.md`

2907 octets.

```markdown
# Monoplace low-poly v0.1 (cassable)

Fichiers :
- `monoplace.glb` : le modèle, à glisser dans le dossier du projet Godot 4.
- `generer_voiture.py` : script Blender qui génère et exporte la voiture. Tout se règle dans `CONFIG` en haut du fichier.
- `rendre_vues.py` : rendus de contrôle (Cycles CPU), dans `rendus/`. Quadrillage au sol : 0,5 m.

Régénérer : `blender -b -P generer_voiture.py -- --out monoplace.glb`
(ou `pip install bpy` puis `python generer_voiture.py --out monoplace.glb`). Testé avec Blender 5.3.

## Conventions
- Mètres, Y vers le haut (glTF/Godot). Avant de la voiture vers **+Z** (Vector3.MODEL_FRONT de Godot), gauche du pilote vers **+X**.
- Origine de la voiture : au sol, au milieu de l'empattement.
- Dimensions : 5,50 m de long, 1,96 m de large, 0,99 m de haut, empattement 3,60 m, voies 1,62 m (AV) et 1,56 m (AR).
- 781 faces (1 662 triangles), facettes plates, aucune texture.

## Pièces (toutes enfants directes de `Car`)
| Nœud | Pivot (origine) | Fixée à |
|---|---|---|
| Monocoque | centre de la coque | (pièce de base) |
| Cockpit, Driver | ouverture du cockpit / siège | Monocoque |
| Nose | jonction nez-coque | Monocoque |
| FrontWing | point d'attache des pylônes sous le nez | Nose |
| RearWing | mât central sur la boîte | Gearbox |
| EngineCover | haut de la boîte | Monocoque |
| RollHoop (arceau + prise d'air) | base de l'arceau | Monocoque |
| Sidepod_L / Sidepod_R | flanc de la coque | Monocoque |
| Mirror_L / Mirror_R | pied du rétroviseur | Monocoque |
| Floor (fond plat + diffuseur) | centre du fond | Monocoque |
| Gearbox | centre de la boîte | Monocoque |
| Suspension_F_L, _F_R, _R_L, _R_R | ancrage intérieur des triangles | Monocoque (AV), Gearbox (AR) |
| Wheel_F_L, _F_R, _R_L, _R_R | axe de la roue (rotation autour de X) | Suspension du même coin |

Chaque pièce porte des métadonnées (extras glTF) : `part`, `attach_to`, `breakable`, `detachable`, `health`, `mass_kg`, et pour les roues `axle`, `side`, `radius`, `width`, `steer`, `driven`. Les versions récentes de Godot 4 les importent en métadonnée `extras` sur le nœud (`node.get_meta("extras")`) ; à vérifier sur ta version, sinon un petit script d'import suffit.

## Matériaux
`Team_Primary` (bleu-vert) et `Team_Secondary` (jaune) portent la livrée : changer leur couleur dans Godot repeint toute l'écurie. Les autres : `Carbon`, `Tyre`, `Rim`, `Suspension`, `Intake`, `Cockpit`, `Helmet`, `Visor`.

## Plus tard : concepts exotiques
Les roues et suspensions sont générées depuis la liste `CONFIG["axles"]`. Une six-roues = ajouter un essieu (ex. `{"id": "F2", "y": -1.2, ...}`) : il produit `Wheel_F2_L`, `Suspension_F2_L`, etc. sans autre changement. Le fond plat est déjà une pièce à part pour l'effet de sol.

> **Remplacé (13/12/2026)** par le configurateur web : voir `../../configurateur/`. Ce script Blender n'est plus maintenu.
```

### `archive/generateur-blender/generer_voiture.py`

20863 octets.

```python
"""
Grand Prix : monoplace low-poly générée par code (Blender 5.x).

Usage :
    blender -b -P generer_voiture.py -- --out monoplace.glb
    # ou, avec le module bpy de PyPI :
    python generer_voiture.py --out monoplace.glb

Conventions (voir LISEZMOI.md) :
- Unités : mètres. Blender est Z-haut ; l'export glTF convertit en Y-haut.
- Avant de la voiture vers -Y dans Blender, donc vers +Z en glTF/Godot
  (Godot : Vector3.MODEL_FRONT = +Z). La gauche du pilote est +X.
- Origine de la voiture : au sol, au milieu de l'empattement.
- Chaque pièce est un objet séparé, enfant direct de "Car", avec son origine
  sur son point d'attache (pivot). Les roues ont leur origine sur leur axe.
- Les métadonnées de chaque pièce (propriétés personnalisées Blender)
  partent dans les "extras" glTF.
"""

import math
import os
import sys

import bpy  # à importer avant bmesh (module bpy de PyPI)
import bmesh
from mathutils import Vector

# ---------------------------------------------------------------------------
# Configuration : tout ce qui définit la voiture est ici.
# ---------------------------------------------------------------------------

CONFIG = {
    # Couleurs d'écurie en sRGB (0..1). Deux matériaux séparés, faciles à changer.
    "team": {
        "primary": (0.02, 0.48, 0.50),    # bleu-vert
        "secondary": (0.97, 0.76, 0.10),  # jaune
    },
    # Essieux : la liste pilote roues et suspensions. Pour une six-roues,
    # il suffira d'ajouter un essieu (ex. "F2") : rien d'autre à changer.
    # y = position longitudinale (négatif = avant), track = voie (entraxe des roues).
    "axles": [
        {"id": "F", "y": -1.80, "track": 1.62, "radius": 0.330, "width": 0.30,
         "steer": True, "driven": False},
        {"id": "R", "y": 1.80, "track": 1.56, "radius": 0.345, "width": 0.40,
         "steer": False, "driven": True},
    ],
    "wheel_segments": 14,
    # Masses indicatives (kg) pour la physique de casse, pas pour la dynamique.
    "mass": {
        "Monocoque": 60, "Nose": 8, "FrontWing": 9, "RearWing": 10,
        "Sidepod": 12, "EngineCover": 6, "RollHoop": 4, "Floor": 18,
        "Gearbox": 40, "Mirror": 0.5, "Driver": 5, "Cockpit": 1,
        "Wheel": 12, "Suspension": 4,
    },
}

# ---------------------------------------------------------------------------
# Matériaux
# ---------------------------------------------------------------------------


def srgb_to_linear(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


MATERIAL_DEFS = {
    # nom : (couleur sRGB, rugosité, métallique)
    "Team_Primary": (None, 0.45, 0.0),
    "Team_Secondary": (None, 0.45, 0.0),
    "Carbon": ((0.10, 0.10, 0.11), 0.6, 0.0),
    "Tyre": ((0.06, 0.06, 0.06), 0.9, 0.0),
    "Rim": ((0.55, 0.56, 0.58), 0.35, 0.6),
    "Suspension": ((0.18, 0.18, 0.20), 0.5, 0.2),
    "Intake": ((0.02, 0.02, 0.02), 0.9, 0.0),
    "Cockpit": ((0.03, 0.03, 0.035), 0.8, 0.0),
    "Helmet": ((0.92, 0.92, 0.90), 0.3, 0.0),
    "Visor": ((0.05, 0.07, 0.10), 0.1, 0.3),
}


def make_materials():
    mats = {}
    for name, (color, rough, metal) in MATERIAL_DEFS.items():
        if name == "Team_Primary":
            color = CONFIG["team"]["primary"]
        elif name == "Team_Secondary":
            color = CONFIG["team"]["secondary"]
        lin = srgb_to_linear(color) + (1.0,)
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = lin
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        m.diffuse_color = lin
        mats[name] = m
    return mats


# ---------------------------------------------------------------------------
# Construction de maillages (coordonnées monde, origine replacée ensuite)
# ---------------------------------------------------------------------------


class MeshBuilder:
    def __init__(self):
        self.verts = []
        self.faces = []      # (indices, nom_materiau)

    def v(self, p):
        self.verts.append(Vector(p))
        return len(self.verts) - 1

    def face(self, idx, mat):
        self.faces.append((list(idx), mat))

    # Lofte des anneaux de points 3D (même nombre de points par anneau).
    def loft(self, rings, mat, cap_start=None, cap_end=None, closed=True):
        ids = [[self.v(p) for p in ring] for ring in rings]
        n = len(rings[0])
        last = n if closed else n - 1
        for a, b in zip(ids, ids[1:]):
            for j in range(last):
                k = (j + 1) % n
                self.face((a[j], a[k], b[k], b[j]), mat)
        if cap_start:
            self.face(list(reversed(ids[0])), cap_start)
        if cap_end:
            self.face(ids[-1], cap_end)
        return ids

    def box(self, center, size, mat):
        cx, cy, cz = center
        sx, sy, sz = (s / 2 for s in size)
        ring = lambda y: [(cx - sx, y, cz - sz), (cx + sx, y, cz - sz),
                          (cx + sx, y, cz + sz), (cx - sx, y, cz + sz)]
        self.loft([ring(cy - sy), ring(cy + sy)], mat, mat, mat)

    # Poutre de section rectangulaire entre deux points (bras de suspension...).
    def beam(self, p1, p2, w, h, mat):
        p1, p2 = Vector(p1), Vector(p2)
        d = (p2 - p1).normalized()
        up = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
        side = d.cross(up).normalized()
        up = side.cross(d).normalized()
        offs = [(-w, -h), (w, -h), (w, h), (-w, h)]
        ring = lambda p: [p + side * (a / 2) + up * (b / 2) for a, b in offs]
        self.loft([ring(p1), ring(p2)], mat, mat, mat)

    def to_object(self, name, mats, origin, parent, props):
        origin = Vector(origin)
        mesh = bpy.data.meshes.new(name)
        mat_names = []
        for _, m in self.faces:
            if m not in mat_names:
                mat_names.append(m)
        mesh.from_pydata([p - origin for p in self.verts], [],
                         [f for f, _ in self.faces])
        for m in mat_names:
            mesh.materials.append(mats[m])
        for poly, (_, m) in zip(mesh.polygons, self.faces):
            poly.material_index = mat_names.index(m)
            poly.use_smooth = False  # facettes plates, style années 90
        # Normales vers l'extérieur.
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        obj.location = origin
        obj.parent = parent
        for k, val in props.items():
            obj[k] = val
        bpy.context.scene.collection.objects.link(obj)
        return obj


# Profils de section ---------------------------------------------------------


def oct_ring(y, hw, zb, zt, x0=0.0):
    """Section octogonale symétrique (coque, nez, capot)."""
    h = zt - zb
    return [
        (x0 - hw * 0.70, y, zb), (x0 + hw * 0.70, y, zb),
        (x0 + hw, y, zb + h * 0.22), (x0 + hw, y, zt - h * 0.30),
        (x0 + hw * 0.60, y, zt), (x0 - hw * 0.60, y, zt),
        (x0 - hw, y, zt - h * 0.30), (x0 - hw, y, zb + h * 0.22),
    ]


def pod_ring(y, xi, xo, zb, zt, s):
    """Section de ponton : bord intérieur droit, angle extérieur chanfreiné."""
    c = min(0.12, (xo - xi) * 0.4, (zt - zb) * 0.4)
    pts = [(xi, zb), (xo - 0.04, zb), (xo, zb + 0.04),
           (xo, zt - c), (xo - c, zt), (xi, zt)]
    return [(s * x, y, z) for x, z in pts]


def foil_ring(x, le, top, te, bot):
    """Profil d'aile (losange) dans le plan Y-Z, à l'abscisse x."""
    return [(x, le[0], le[1]), (x, top[0], top[1]),
            (x, te[0], te[1]), (x, bot[0], bot[1])]


def interp_sections(sections, y):
    for a, b in zip(sections, sections[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in range(4))
    raise ValueError(y)


# ---------------------------------------------------------------------------
# Pièces
# ---------------------------------------------------------------------------

# (y, demi-largeur, bas, haut) de la monocoque
MONO_SECTIONS = [
    (-1.50, 0.150, 0.14, 0.48),
    (-1.10, 0.200, 0.10, 0.57),
    (-0.65, 0.270, 0.07, 0.64),
    (-0.20, 0.340, 0.06, 0.58),
    (0.30, 0.380, 0.06, 0.60),
    (0.60, 0.370, 0.06, 0.66),
]


def part_props(part, attach_to, mass_key, **extra):
    p = {"part": part, "attach_to": attach_to, "breakable": True,
         "detachable": True, "health": 100.0,
         "mass_kg": float(CONFIG["mass"][mass_key])}
    p.update(extra)
    return p


def build_monocoque(mats, root):
    mb = MeshBuilder()
    rings = [oct_ring(*s) for s in MONO_SECTIONS]
    mb.loft(rings, "Team_Primary", "Carbon", "Carbon")
    props = part_props("monocoque", "", "Monocoque")
    props.update(breakable=False, detachable=False)
    return mb.to_object("Monocoque", mats, (0, -0.4, 0.30), root, props)


def build_cockpit(mats, root):
    """Ouverture du cockpit (fond noir posé sur la coque)."""
    mb = MeshBuilder()
    rings = []
    for y in (-0.55, -0.20, 0.25):
        _, hw, _, zt = interp_sections(MONO_SECTIONS, y)
        w = hw * 0.55
        rings.append([(-w, y, zt - 0.03), (w, y, zt - 0.03),
                      (w, y, zt + 0.006), (-w, y, zt + 0.006)])
    mb.loft(rings, "Cockpit", "Cockpit", "Cockpit")
    props = part_props("cockpit", "Monocoque", "Cockpit")
    props.update(breakable=False, detachable=False)
    return mb.to_object("Cockpit", mats, (0, -0.15, 0.58), root, props)


def build_driver(mats, root):
    """Casque du pilote : sphère low-poly + visière."""
    mb = MeshBuilder()
    c = Vector((0, -0.05, 0.66))
    r = 0.13
    lat, lon = 5, 8
    rings = []
    for i in range(1, lat):
        a = math.pi * i / lat
        rings.append([c + Vector((r * math.sin(a) * math.cos(2 * math.pi * j / lon),
                                  r * math.sin(a) * math.sin(2 * math.pi * j / lon),
                                  r * math.cos(a))) for j in range(lon)])
    ids = mb.loft(rings, "Helmet")
    top, bot = mb.v(c + Vector((0, 0, r))), mb.v(c - Vector((0, 0, r)))
    for j in range(lon):
        k = (j + 1) % lon
        mb.face((top, ids[0][j], ids[0][k]), "Helmet")
        mb.face((bot, ids[-1][k], ids[-1][j]), "Helmet")
    # visière vers l'avant (-Y)
    mb.box((0, c.y - r * 0.92, c.z + 0.01), (0.15, 0.03, 0.05), "Visor")
    props = part_props("driver", "Cockpit", "Driver")
    props.update(breakable=False, detachable=False)
    return mb.to_object("Driver", mats, (0, -0.05, 0.55), root, props)


def build_nose(mats, root):
    mb = MeshBuilder()
    secs = [(-1.50, 0.150, 0.14, 0.48), (-2.00, 0.110, 0.18, 0.40),
            (-2.50, 0.070, 0.20, 0.32), (-2.86, 0.035, 0.22, 0.27)]
    rings = [oct_ring(*s) for s in reversed(secs)]
    mb.loft(rings, "Team_Primary", "Team_Secondary", None)
    # bande de couleur secondaire sur le dessus
    return mb.to_object("Nose", mats, (0, -1.50, 0.31), root,
                        part_props("nose", "Monocoque", "Nose"))


def build_front_wing(mats, root):
    mb = MeshBuilder()
    span = 0.84
    main = lambda x: foil_ring(x, (-2.98, 0.090), (-2.84, 0.118),
                               (-2.62, 0.100), (-2.84, 0.074))
    flap = lambda x: foil_ring(x, (-2.72, 0.130), (-2.62, 0.170),
                               (-2.50, 0.235), (-2.63, 0.142))
    mb.loft([main(-span), main(span)], "Team_Secondary", "Team_Secondary", "Team_Secondary")
    for s in (-1, 1):  # volets séparés de part et d'autre du nez
        mb.loft([flap(s * 0.12), flap(s * span)], "Team_Secondary",
                "Team_Secondary", "Team_Secondary")
        mb.box((s * 0.865, -2.73, 0.17), (0.02, 0.54, 0.26), "Team_Primary")  # dérive
        mb.beam((s * 0.045, -2.66, 0.23), (s * 0.07, -2.78, 0.11), 0.018, 0.06,
                "Carbon")  # pylône
    return mb.to_object("FrontWing", mats, (0, -2.72, 0.21), root,
                        part_props("front_wing", "Nose", "FrontWing"))


def build_rear_wing(mats, root):
    mb = MeshBuilder()
    span = 0.49
    main = lambda x: foil_ring(x, (1.98, 0.780), (2.10, 0.825),
                               (2.26, 0.835), (2.10, 0.770))
    flap = lambda x: foil_ring(x, (2.24, 0.870), (2.32, 0.910),
                               (2.46, 0.975), (2.33, 0.885))
    beam_w = lambda x: foil_ring(x, (2.06, 0.400), (2.15, 0.430),
                                 (2.30, 0.450), (2.16, 0.395))
    for f, mat in ((main, "Team_Secondary"), (flap, "Team_Secondary"),
                   (beam_w, "Carbon")):
        mb.loft([f(-span), f(span)], mat, mat, mat)
    for s in (-1, 1):
        mb.box((s * 0.505, 2.22, 0.66), (0.025, 0.56, 0.68), "Team_Primary")
    mb.box((0, 2.12, 0.60), (0.03, 0.14, 0.40), "Carbon")  # mât central
    return mb.to_object("RearWing", mats, (0, 2.10, 0.40), root,
                        part_props("rear_wing", "Gearbox", "RearWing"))


def build_sidepod(mats, root, side):
    s = 1 if side == "L" else -1
    mb = MeshBuilder()
    rings = [pod_ring(-0.45, 0.30, 0.74, 0.08, 0.46, s),
             pod_ring(-0.25, 0.30, 0.76, 0.07, 0.48, s),
             pod_ring(0.60, 0.33, 0.71, 0.07, 0.45, s),
             pod_ring(1.10, 0.30, 0.53, 0.09, 0.35, s),
             pod_ring(1.50, 0.20, 0.28, 0.12, 0.25, s)]
    mb.loft(rings, "Team_Primary", "Intake", "Carbon")
    name = f"Sidepod_{side}"
    return mb.to_object(name, mats, (s * 0.34, 0.20, 0.27), root,
                        part_props("sidepod", "Monocoque", "Sidepod", side=side))


def build_engine_cover(mats, root):
    mb = MeshBuilder()
    secs = [(0.50, 0.36, 0.12, 0.86), (0.90, 0.30, 0.14, 0.74),
            (1.40, 0.20, 0.16, 0.58), (1.95, 0.11, 0.18, 0.42)]
    mb.loft([oct_ring(*s) for s in secs], "Team_Primary", "Carbon", "Carbon")
    return mb.to_object("EngineCover", mats, (0, 0.55, 0.45), root,
                        part_props("engine_cover", "Monocoque", "EngineCover"))


def build_roll_hoop(mats, root):
    """Arceau de sécurité + prise d'air au-dessus du pilote."""
    mb = MeshBuilder()
    secs = [(0.12, 0.10, 0.60, 0.98), (0.30, 0.14, 0.60, 0.97),
            (0.56, 0.16, 0.60, 0.88)]
    mb.loft([oct_ring(*s) for s in secs], "Team_Secondary", "Intake", "Team_Secondary")
    return mb.to_object("RollHoop", mats, (0, 0.30, 0.62), root,
                        part_props("roll_hoop", "Monocoque", "RollHoop"))


def build_gearbox(mats, root):
    mb = MeshBuilder()
    mb.box((0, 1.92, 0.29), (0.22, 0.56, 0.24), "Carbon")
    props = part_props("gearbox", "Monocoque", "Gearbox")
    props.update(detachable=False)
    return mb.to_object("Gearbox", mats, (0, 1.65, 0.29), root, props)


def build_floor(mats, root):
    """Fond plat + diffuseur (support futur pour l'effet de sol)."""
    mb = MeshBuilder()
    t = 0.02
    sec = [(-0.75, 0.25, 0.030), (-0.45, 0.72, 0.030), (1.30, 0.72, 0.030),
           (1.55, 0.50, 0.030), (1.70, 0.50, 0.040), (2.15, 0.50, 0.170)]
    rings = [[(-hw, y, z), (hw, y, z), (hw, y, z + t), (-hw, y, z + t)]
             for y, hw, z in sec]
    mb.loft(rings, "Carbon", "Carbon", "Carbon")
    return mb.to_object("Floor", mats, (0, 0.40, 0.04), root,
                        part_props("floor", "Monocoque", "Floor"))


def build_mirror(mats, root, side):
    s = 1 if side == "L" else -1
    mb = MeshBuilder()
    base = (s * 0.28, -0.52, 0.60)
    head = (s * 0.44, -0.56, 0.68)
    mb.beam(base, head, 0.015, 0.015, "Carbon")
    mb.box((s * 0.47, -0.56, 0.69), (0.11, 0.03, 0.05), "Team_Primary")
    return mb.to_object(f"Mirror_{side}", mats, base, root,
                        part_props("mirror", "Monocoque", "Mirror", side=side))


def build_wheel(mats, root, axle, side):
    s = 1 if side == "L" else -1
    r, w, n = axle["radius"], axle["width"], CONFIG["wheel_segments"]
    cx = s * axle["track"] / 2
    center = Vector((cx, axle["y"], r))
    mb = MeshBuilder()

    def ring(x, rad):
        return [center + Vector((x, rad * math.cos(2 * math.pi * i / n),
                                 rad * math.sin(2 * math.pi * i / n)))
                for i in range(n)]

    rr = r * 0.60      # rayon de la jante
    inset = 0.035      # retrait de la jante
    hw = w / 2
    # flanc ext. -> bande de roulement -> flanc int. (pneu)
    ids = mb.loft([ring(hw, rr), ring(hw, r), ring(-hw, r), ring(-hw, rr)], "Tyre")
    # cuvettes de jante des deux côtés
    for x, sgn in ((hw, -1), (-hw, 1)):
        rim = mb.loft([ring(x, rr), ring(x + sgn * inset, rr)], "Rim")
        mb.face(rim[-1], "Rim")
    props = {"part": "wheel", "attach_to": f"Suspension_{axle['id']}_{side}",
             "breakable": False, "detachable": True, "health": 100.0,
             "mass_kg": float(CONFIG["mass"]["Wheel"]), "axle": axle["id"],
             "side": side, "radius": r, "width": w,
             "steer": axle["steer"], "driven": axle["driven"]}
    return mb.to_object(f"Wheel_{axle['id']}_{side}", mats, center, root, props)


def build_suspension(mats, root, axle, side):
    """Triangles sup./inf., biellette de poussée et porte-moyeu."""
    s = 1 if side == "L" else -1
    r, y = axle["radius"], axle["y"]
    x_in = s * 0.12
    x_out = s * (axle["track"] / 2 - axle["width"] / 2 + 0.02)
    mb = MeshBuilder()
    t = 0.028
    for z_in, z_out in ((0.22, r - 0.11), (0.40, r + 0.11)):
        out = (x_out, y, z_out)
        mb.beam((x_in, y - 0.22, z_in), out, t, t * 0.6, "Suspension")
        mb.beam((x_in, y + 0.22, z_in), out, t, t * 0.6, "Suspension")
    mb.beam((x_out * 0.97, y + 0.02, r - 0.09), (s * 0.14, y + 0.05, 0.46),
            0.022, 0.022, "Suspension")  # biellette
    mb.box((x_out + s * 0.02, y, r), (0.04, 0.09, 0.26), "Suspension")  # porte-moyeu
    props = {"part": "suspension", "attach_to": "Monocoque" if axle["id"].startswith("F")
             else "Gearbox", "breakable": True, "detachable": True, "health": 100.0,
             "mass_kg": float(CONFIG["mass"]["Suspension"]),
             "axle": axle["id"], "side": side}
    return mb.to_object(f"Suspension_{axle['id']}_{side}", mats, (x_in, y, 0.31),
                        root, props)


# ---------------------------------------------------------------------------
# Assemblage
# ---------------------------------------------------------------------------


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras,
                 bpy.data.lights):
        for item in list(coll):
            coll.remove(item)


def build_car():
    clear_scene()
    mats = make_materials()
    root = bpy.data.objects.new("Car", None)
    bpy.context.scene.collection.objects.link(root)
    axles = CONFIG["axles"]
    ys = [a["y"] for a in axles]
    root["wheelbase_m"] = max(ys) - min(ys)
    root["axles"] = [a["id"] for a in axles]
    root["front"] = "+Z (glTF/Godot)"

    build_monocoque(mats, root)
    build_cockpit(mats, root)
    build_driver(mats, root)
    build_nose(mats, root)
    build_front_wing(mats, root)
    build_rear_wing(mats, root)
    build_engine_cover(mats, root)
    build_roll_hoop(mats, root)
    build_gearbox(mats, root)
    build_floor(mats, root)
    for side in ("L", "R"):
        build_sidepod(mats, root, side)
        build_mirror(mats, root, side)
        for axle in axles:
            build_wheel(mats, root, axle, side)
            build_suspension(mats, root, axle, side)
    return root


def export_glb(path):
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", export_yup=True,
        export_extras=True, export_apply=False, export_cameras=False,
        export_lights=False, use_selection=False)


def stats():
    tris = 0
    for o in bpy.data.objects:
        if o.type == "MESH":
            tris += sum(len(p.vertices) - 2 for p in o.data.polygons)
    xs, ys, zs = [], [], []
    for o in bpy.data.objects:
        if o.type == "MESH":
            for v in o.data.vertices:
                p = o.matrix_world @ v.co
                xs.append(p.x); ys.append(p.y); zs.append(p.z)
    return {"triangles": tris,
            "largeur": round(max(xs) - min(xs), 3),
            "longueur": round(max(ys) - min(ys), 3),
            "hauteur": round(max(zs) - min(zs), 3)}


def main(argv):
    out = "monoplace.glb"
    if "--out" in argv:
        out = argv[argv.index("--out") + 1]
    build_car()
    export_glb(os.path.abspath(out))
    print("Export :", out, stats())


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main(args)
```

### `archive/generateur-blender/rendre_vues.py`

4251 octets.

```python
"""
Rendus de contrôle de la monoplace (Cycles CPU, sans GPU).

Usage :
    blender -b -P rendre_vues.py -- --out rendus/
    python rendre_vues.py --out rendus/

Produit des vues 3/4 avant, 3/4 arrière, côté, dessus, face et une vue éclatée
qui montre chaque pièce séparée. Le quadrillage au sol est au pas de 0,5 m.
"""

import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generer_voiture as gen  # noqa: E402


def setup_scene():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = 1400, 800
    sc.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
    sc.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.80, 0.86, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
    sun.data.energy = 3.5
    sun.data.angle = math.radians(8)
    sun.rotation_euler = (math.radians(40), math.radians(-15), math.radians(-35))
    sc.collection.objects.link(sun)

    # Sol + quadrillage 0,5 m (rendu seulement, pas dans le .glb)
    ground_mat = bpy.data.materials.new("Sol")
    ground_mat.use_nodes = True
    ground_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.56, 0.57, 1)
    line_mat = bpy.data.materials.new("Grille")
    line_mat.use_nodes = True
    line_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.35, 0.36, 0.38, 1)
    mats = {"Sol": ground_mat, "Grille": line_mat}
    mb = gen.MeshBuilder()
    mb.box((0, 0, -0.01), (14, 14, 0.02), "Sol")
    for i in range(-12, 13):
        mb.box((i * 0.5, 0, 0.001), (0.012, 12, 0.002), "Grille")
        mb.box((0, i * 0.5, 0.001), (12, 0.012, 0.002), "Grille")
    mb.to_object("Sol", mats, (0, 0, 0), None, {})


def camera(name, loc, target, ortho=None, lens=50):
    cam = bpy.data.objects.new(name, bpy.data.cameras.new(name))
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    if ortho:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = ortho
    else:
        cam.data.lens = lens
    cam.data.clip_end = 100
    bpy.context.scene.collection.objects.link(cam)
    return cam


def render(cam, path):
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("Rendu :", path)


def explode(factor=0.55):
    """Écarte chaque pièce du centre de la voiture, le long de sa position."""
    keep = {"Monocoque", "Cockpit", "Driver"}
    for o in bpy.data.objects:
        if o.parent and o.parent.name == "Car" and o.name not in keep:
            p = o.location.copy()
            d = Vector((p.x * 1.6, p.y * 0.5, max(p.z - 0.25, 0) * 1.5 + 0.15))
            o.location = p + d * factor


def main(argv):
    out = argv[argv.index("--out") + 1] if "--out" in argv else "rendus"
    out = os.path.abspath(out)
    os.makedirs(out, exist_ok=True)
    gen.build_car()
    setup_scene()
    t = (0, 0, 0.35)
    views = [
        ("1_trois_quarts_avant", camera("c1", (-5.2, -6.2, 2.6), t, lens=45)),
        ("2_trois_quarts_arriere", camera("c2", (5.0, 6.4, 2.4), t, lens=45)),
        ("3_cote", camera("c3", (12, 0, 0.5), (0, 0, 0.5), ortho=6.4)),
        ("4_dessus", camera("c4", (0, 0, 12), (0, 0, 0), ortho=6.4)),
        ("5_face", camera("c5", (0, -12, 0.5), (0, 0, 0.5), ortho=3.6)),
    ]
    # Vue de dessus : avant de la voiture vers la gauche de l'image.
    views[3][1].rotation_euler = (0, 0, math.radians(90))
    for name, cam in views:
        render(cam, os.path.join(out, name + ".png"))
    explode()
    render(camera("c6", (-6.0, -7.0, 3.8), (0, 0, 0.4), lens=40),
           os.path.join(out, "6_vue_eclatee.png"))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main(args)
```

---

*Fin de la partie 6 sur 7. Il reste des parties : la rubrique 6 (prochaines étapes) en partie 7.*
