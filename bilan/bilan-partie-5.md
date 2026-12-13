# Bilan de l'exploration « Grand Prix » — partie 5 : rubrique 5 (fichiers produits, suite)

### `configurateur/src/App.vue`

13900 octets.

```vue
<script setup lang="ts">
import { computed, onMounted, reactive, ref, shallowRef, watch } from 'vue'
import { zipSync, strToU8 } from 'fflate'
import { generer, dimensions } from './modele/generateur'
import { exporterGlb } from './modele/export'
import { normaliser, parametresDefaut, TYPES_PIECES, type Palette, type Parametres, type TypePiece } from './modele/parametres'
import { Visionneuse, type Vue } from './vue/visionneuse'
import { Stockage, telecharger, identifiant, type Enregistrement } from './plateforme'
import PanneauForme from './composants/PanneauForme.vue'
import PanneauLivree from './composants/PanneauLivree.vue'
import PanneauCasse from './composants/PanneauCasse.vue'
import PanneauFichiers from './composants/PanneauFichiers.vue'

const BROUILLON = 'gp-configurateur:brouillon'
function lireBrouillon(): Parametres {
  try { const b = localStorage.getItem(BROUILLON); if (b) return normaliser(JSON.parse(b)) } catch { /* rien */ }
  return parametresDefaut()
}

const p = ref<Parametres>(lireBrouillon())
const onglet = ref<'forme' | 'livree' | 'casse' | 'fichiers'>('forme')
const hote = ref<HTMLElement>()
const vis = shallowRef<Visionneuse>()
const stats = reactive({ pieces: 0, triangles: 0, longueur: 0, largeur: 0, hauteur: 0 })
const eclatee = ref(false)
const grille = ref(true)
const selection = ref<string | null>(null)
const masquees = ref<string[]>([])
const message = ref('')
const stockage = new Stockage()
const mode = ref<'partage' | 'local'>('local')
const modeles = ref<Enregistrement<Parametres>[]>([])
const palettes = ref<Enregistrement<Palette>[]>([])
const courant = ref<string | null>(null)
let racine: ReturnType<typeof generer>['racine'] | null = null

// --- Historique (annuler / rétablir) ---------------------------------------------
const passe: string[] = [], futur: string[] = []
let dernier = JSON.stringify(p.value), minuterie = 0, restauration = false
watch(p, () => {
  planifier()
  try { localStorage.setItem(BROUILLON, JSON.stringify(p.value)) } catch { /* rien */ }
  if (restauration) { restauration = false; dernier = JSON.stringify(p.value); return }
  clearTimeout(minuterie)
  minuterie = window.setTimeout(() => {
    const j = JSON.stringify(p.value)
    if (j !== dernier) { passe.push(dernier); futur.length = 0; dernier = j; if (passe.length > 100) passe.shift() }
  }, 350)
}, { deep: true })
const nbPasse = ref(0), nbFutur = ref(0)
const compter = () => { nbPasse.value = passe.length; nbFutur.value = futur.length }
setInterval(compter, 400)
function restaurer(j: string) { restauration = true; p.value = JSON.parse(j) }
function annuler() { if (passe.length) { futur.push(dernier); restaurer(passe.pop()!) } compter() }
function retablir() { if (futur.length) { passe.push(dernier); restaurer(futur.pop()!) } compter() }

// --- Réinitialisation (annulable avec ↶) ------------------------------------------
type Portee = 'tout' | 'forme' | 'livree' | 'casse'
const PORTEES: [Portee, string, string][] = [
  ['tout', 'Tout le modèle', 'Formes, livrée et casse reviennent au modèle par défaut.'],
  ['forme', 'Forme seulement', 'Nez, ailerons, pontons, essieux… La livrée et la casse ne bougent pas.'],
  ['livree', 'Livrée seulement', 'Palette et zones de couleur par défaut.'],
  ['casse', 'Casse seulement', 'Réglages de casse par défaut pour chaque type de pièce.'],
]
const dialogue = ref(false)
function reinitialiser(portee: Portee) {
  const d = parametresDefaut(), cur = p.value
  if (portee === 'tout') p.value = { ...d, name: cur.name }
  else if (portee === 'livree') p.value = { ...cur, palette: d.palette, livery: d.livery }
  else if (portee === 'casse') p.value = { ...cur, breakage: d.breakage }
  else p.value = { ...d, name: cur.name, palette: cur.palette, livery: cur.livery, breakage: cur.breakage }
  dialogue.value = false
  signaler(`${PORTEES.find((x) => x[0] === portee)![1]} : remis par défaut. ↶ pour annuler.`)
}

// --- Génération -------------------------------------------------------------
let prevu = false
function planifier() { if (!prevu) { prevu = true; requestAnimationFrame(reconstruire) } }
function reconstruire() {
  prevu = false
  const r = generer(p.value)
  racine = r.racine
  vis.value?.setVoiture(r.racine)
  r.racine.updateMatrixWorld(true)
  const d = dimensions(r.racine)
  Object.assign(stats, { pieces: r.pieces, triangles: r.triangles, ...d })
}

const typeSel = computed(() => {
  const o = selection.value ? racine?.getObjectByName(selection.value) : null
  return o ? { nom: o.name, type: o.userData.part as TypePiece, attache: String(o.userData.attach_to || '') } : null
})

function signaler(m: string) { message.value = m; setTimeout(() => { if (message.value === m) message.value = '' }, 4000) }

// --- Fichiers ---------------------------------------------------------------
const nomFichier = computed(() => (p.value.name || 'monoplace').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[^\w-]+/g, '-').toLowerCase())
async function exporterZip() {
  if (!racine) return
  const glb = new Uint8Array(await exporterGlb(racine))
  const zip = zipSync({ [`${nomFichier.value}.glb`]: glb, [`${nomFichier.value}.json`]: strToU8(JSON.stringify(p.value, null, 2)) })
  signaler(await telecharger(`${nomFichier.value}.zip`, new Blob([zip as BlobPart])))
}
async function telechargerJson() { signaler(await telecharger(`${nomFichier.value}.json`, JSON.stringify(p.value, null, 2))) }
async function copier() {
  try { await navigator.clipboard.writeText(JSON.stringify(p.value, null, 2)); signaler('JSON copié.') } catch { signaler('Copie refusée par le navigateur.') }
}
function appliquerJson(t: string) {
  try { p.value = normaliser(JSON.parse(t)); signaler('Paramètres appliqués.') } catch { signaler('JSON invalide : rien n\'a changé.') }
}
async function rafraichir() {
  try {
    modeles.value = await stockage.lister<Parametres>('cars')
    palettes.value = await stockage.lister<Palette>('palettes')
  } catch { signaler('Impossible de lire les modèles enregistrés.') }
}
async function enregistrer(copie = false) {
  const id = copie || !courant.value ? identifiant() : courant.value
  const name = copie ? `${p.value.name} (copie)` : p.value.name
  if (copie) p.value.name = name
  try {
    await stockage.enregistrer('cars', { id, name, updatedAt: new Date().toISOString(), data: JSON.parse(JSON.stringify(p.value)) })
    courant.value = id
    signaler(`« ${name} » enregistré.`)
    await rafraichir()
  } catch (e: any) { signaler(`Enregistrement impossible (${e?.code ?? 'erreur'}).`) }
}
function charger(m: Enregistrement<Parametres>) { p.value = normaliser(m.data); courant.value = m.id; signaler(`« ${m.name} » chargé.`) }
async function supprimer(col: string, id: string) {
  await stockage.supprimer(col, id).catch(() => signaler('Suppression impossible.'))
  if (col === 'cars' && id === courant.value) courant.value = null
  await rafraichir()
}
async function enregistrerPalette(pal: Palette) {
  await stockage.enregistrer('palettes', { id: identifiant(), name: pal.name, updatedAt: new Date().toISOString(), data: pal })
    .catch(() => signaler('Enregistrement impossible.'))
  await rafraichir()
}
function nouveau() { p.value = parametresDefaut(); courant.value = null }

// --- Vue 3D -------------------------------------------------------------------
function vue(v: Vue) { vis.value?.vue(v) }
watch(eclatee, (v) => vis.value?.setEclatement(v ? 1 : 0))
watch(grille, (v) => vis.value?.setGrille(v))
function retirer() {
  if (!selection.value || !vis.value) return
  vis.value.masquer(selection.value, true)
  masquees.value = vis.value.piecesMasquees
  vis.value.selectionner(null)
}
function toutRemettre() { vis.value?.toutAfficher(); masquees.value = [] }

onMounted(async () => {
  const v = new Visionneuse(hote.value!)
  const sombre = matchMedia('(prefers-color-scheme: dark)')
  const fond = () => v.setFond(getComputedStyle(document.documentElement).getPropertyValue('--sky').trim() || '#c9d3dd')
  fond(); sombre.addEventListener('change', fond)
  new MutationObserver(fond).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] })
  v.onSelection = (n) => { selection.value = n }
  vis.value = v
  reconstruire()
  addEventListener('keydown', (e) => {
    if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'z' && !(e.target instanceof HTMLTextAreaElement)) {
      e.preventDefault(); e.shiftKey ? retablir() : annuler()
    }
  })
  // Accès pour les outils automatiques (rendus et exports sans clics).
  ;(window as any).gp = {
    setParams: (o: unknown) => { p.value = normaliser(o); reconstruire() },
    getParams: () => JSON.parse(JSON.stringify(p.value)),
    vue: (x: Vue) => { v.vue(x) },
    eclater: (x: boolean) => { eclatee.value = x },
    exportGlbBase64: async () => {
      const b = new Uint8Array(await exporterGlb(racine!))
      let s = ''; for (let i = 0; i < b.length; i += 0x8000) s += String.fromCharCode(...b.subarray(i, i + 0x8000))
      return btoa(s)
    },
  }
  mode.value = await stockage.init()
  await rafraichir()
})
</script>

<template>
  <div class="app">
    <header>
      <div class="titre">
        <h1>Configurateur de monoplace</h1>
        <input class="nom-modele" v-model="p.name" aria-label="Nom du modèle" />
      </div>
      <div class="stats">
        <span><b>{{ stats.longueur.toFixed(2) }}</b> × <b>{{ stats.largeur.toFixed(2) }}</b> × <b>{{ stats.hauteur.toFixed(2) }}</b> m</span>
        <span><b>{{ stats.pieces }}</b> pièces</span>
        <span><b>{{ stats.triangles }}</b> triangles</span>
      </div>
      <div class="ligne">
        <button class="bouton icone" @click="annuler" :disabled="!nbPasse" title="Annuler la dernière modification (Ctrl+Z)" aria-label="Annuler la dernière modification">↶</button>
        <button class="bouton icone" @click="retablir" :disabled="!nbFutur" title="Refaire la modification annulée (Ctrl+Maj+Z)" aria-label="Refaire la modification annulée">↷</button>
        <button class="bouton" @click="dialogue = true" title="Revenir au modèle par défaut">Réinitialiser…</button>
        <button class="bouton plein" @click="exporterZip">Exporter .glb</button>
      </div>
    </header>

    <main>
      <section class="scene">
        <div ref="hote" class="hote" />
        <div class="barre">
          <div class="groupe">
            <button v-for="[k, l] in ([['trois-quarts', '3/4 avant'], ['arriere', '3/4 arrière'], ['cote', 'Côté'], ['dessus', 'Dessus'], ['face', 'Face']] as [Vue, string][])"
              :key="k" class="puce" @click="vue(k)">{{ l }}</button>
          </div>
          <div class="groupe">
            <label class="interrupteur"><input type="checkbox" v-model="eclatee" /><span />Vue éclatée</label>
            <label class="interrupteur"><input type="checkbox" v-model="grille" /><span />Grille 0,5 m</label>
          </div>
        </div>
        <div v-if="typeSel" class="fiche">
          <div class="fiche-titre"><b>{{ typeSel.nom }}</b><button class="lien" aria-label="Fermer" @click="vis?.selectionner(null)">×</button></div>
          <div class="fiche-type">{{ TYPES_PIECES[typeSel.type] }}<template v-if="typeSel.attache"> · fixée à {{ typeSel.attache }}</template></div>
          <div class="fiche-casse">
            <span>{{ p.breakage[typeSel.type].breakable ? 'Cassable' : 'Incassable' }}</span>
            <span>{{ p.breakage[typeSel.type].detachable ? 'Détachable' : 'Fixe' }}</span>
            <span>{{ p.breakage[typeSel.type].health }} PV</span>
            <span>{{ p.breakage[typeSel.type].mass_kg }} kg</span>
          </div>
          <div class="ligne">
            <button class="bouton" @click="retirer">Retirer la pièce</button>
            <button class="bouton" @click="onglet = 'casse'">Régler la casse</button>
          </div>
        </div>
        <button v-if="masquees.length" class="bouton remettre" @click="toutRemettre">Remettre les {{ masquees.length }} pièces retirées</button>
        <div v-if="message" class="message" role="status">{{ message }}</div>
        <div v-if="dialogue" class="voile" @click.self="dialogue = false" @keydown.esc="dialogue = false">
          <div class="dialogue" role="dialog" aria-modal="true" aria-labelledby="titre-reinit">
            <h2 id="titre-reinit">Revenir au modèle par défaut ?</h2>
            <p>Le nom du modèle est conservé. Vous pourrez annuler avec ↶.</p>
            <button v-for="[k, l, d] in PORTEES" :key="k" class="choix" @click="reinitialiser(k)"><b>{{ l }}</b><span>{{ d }}</span></button>
            <button class="bouton" @click="dialogue = false">Garder mes réglages</button>
          </div>
        </div>
      </section>

      <aside>
        <nav class="onglets" role="tablist">
          <button v-for="[k, l] in ([['forme', 'Forme'], ['livree', 'Livrée'], ['casse', 'Casse'], ['fichiers', 'Fichiers']] as const)" :key="k"
            role="tab" :aria-selected="onglet === k" @click="onglet = k">{{ l }}</button>
        </nav>
        <div class="contenu">
          <PanneauForme v-if="onglet === 'forme'" v-model="p" />
          <PanneauLivree v-else-if="onglet === 'livree'" v-model="p" :palettes="palettes" @enregistrer="enregistrerPalette" @supprimer="(id) => supprimer('palettes', id)" />
          <PanneauCasse v-else-if="onglet === 'casse'" v-model="p" :type="typeSel?.type ?? null" />
          <PanneauFichiers v-else :modeles="modeles" :mode="mode" :json="JSON.stringify(p, null, 2)" :courant="courant"
            @charger="charger" @supprimer="(id) => supprimer('cars', id)" @enregistrer="enregistrer()" @dupliquer="enregistrer(true)"
            @nouveau="nouveau" @glb="exporterZip" @telecharger-json="telechargerJson" @appliquer="appliquerJson" @copier="copier" />
        </div>
      </aside>
    </main>
  </div>
</template>
```

### `configurateur/src/composants/Curseur.vue`

1433 octets.

```vue
<script setup lang="ts">
const props = withDefaults(defineProps<{ label: string; min: number; max: number; step?: number; unite?: string }>(), { step: 0.01, unite: 'm' })
const v = defineModel<number>({ required: true })
const dec = Math.max(0, -Math.floor(Math.log10(props.step)))
function saisie(e: Event) {
  const n = parseFloat((e.target as HTMLInputElement).value.replace(',', '.'))
  if (!Number.isNaN(n)) v.value = n
}
</script>

<template>
  <label class="curseur">
    <span class="nom">{{ label }}</span>
    <input type="range" :min="min" :max="max" :step="step" :value="v" @input="v = +($event.target as HTMLInputElement).value" />
    <span class="val"><input inputmode="decimal" :value="v.toFixed(dec)" @change="saisie" :aria-label="label" /><small>{{ unite }}</small></span>
  </label>
</template>

<style scoped>
.curseur { display: grid; grid-template-columns: minmax(0, 9.5em) minmax(0, 1fr) 6.2em; align-items: center; gap: 10px; padding: 3px 0; font-size: 14px; }
.nom { color: var(--ink2); }
input[type=range] { width: 100%; accent-color: var(--accent); height: 28px; }
.val { display: flex; align-items: center; gap: 3px; }
.val input { width: 100%; font: inherit; font-variant-numeric: tabular-nums; padding: 4px 6px; border: 1px solid var(--line); border-radius: 6px; background: var(--field); color: var(--ink); text-align: right; }
small { color: var(--ink2); font-size: 12px; min-width: 1.4em; }
</style>
```

### `configurateur/src/composants/PanneauCasse.vue`

2525 octets.

```vue
<script setup lang="ts">
import { CASSE_DEFAUT, TYPES_PIECES, type Parametres, type TypePiece } from '../modele/parametres'
const p = defineModel<Parametres>({ required: true })
defineProps<{ type: string | null }>()
const types = Object.keys(TYPES_PIECES) as TypePiece[]
function reinitialiser() { p.value.breakage = structuredClone(CASSE_DEFAUT) }
</script>

<template>
  <div class="panneau">
    <p class="aide">Réglages par type de pièce, exportés dans les métadonnées (extras) de chaque nœud du .glb. Cliquez une pièce dans la vue 3D pour retrouver sa ligne.</p>
    <div class="scroll">
      <table>
        <thead><tr><th>Pièce</th><th title="Peut se casser">Casse</th><th title="Peut se détacher">Détache</th><th>PV</th><th>kg</th><th title="Part d'appui perdue si la pièce manque (0 à 1)">Appui</th><th>Débris</th></tr></thead>
        <tbody>
          <tr v-for="t in types" :key="t" :class="{ actif: t === type }">
            <td>{{ TYPES_PIECES[t] }}</td>
            <td><input type="checkbox" v-model="p.breakage[t].breakable" :aria-label="'Cassable : ' + TYPES_PIECES[t]" /></td>
            <td><input type="checkbox" v-model="p.breakage[t].detachable" :aria-label="'Détachable : ' + TYPES_PIECES[t]" /></td>
            <td><input type="number" min="0" step="5" v-model.number="p.breakage[t].health" /></td>
            <td><input type="number" min="0" step="0.1" v-model.number="p.breakage[t].mass_kg" /></td>
            <td><input type="number" min="0" max="1" step="0.01" v-model.number="p.breakage[t].aero_loss" /></td>
            <td><input type="number" min="0" step="1" v-model.number="p.breakage[t].debris" /></td>
          </tr>
        </tbody>
      </table>
    </div>
    <button class="bouton" @click="reinitialiser">Revenir aux valeurs par défaut</button>
  </div>
</template>

<style scoped>
table { border-collapse: collapse; width: 100%; font-size: 13px; }
th { text-align: left; font-weight: 600; color: var(--ink2); padding: 6px 4px; border-bottom: 1px solid var(--line); white-space: nowrap; }
td { padding: 3px 4px; border-bottom: 1px solid var(--line); }
td:first-child { min-width: 8.5em; }
tr.actif td { background: var(--accent-soft); }
td input[type=number] { width: 3.9em; font: inherit; padding: 4px; border: 1px solid var(--line); border-radius: 5px; background: var(--field); color: var(--ink); }
td input[type=checkbox] { width: 18px; height: 18px; accent-color: var(--accent); }
.aide { font-size: 14px; color: var(--ink2); margin: 0 0 10px; }
</style>
```

### `configurateur/src/composants/PanneauFichiers.vue`

3685 octets.

```vue
<script setup lang="ts">
import { ref, watch } from 'vue'
import type { Enregistrement } from '../plateforme'
import type { Parametres } from '../modele/parametres'

const props = defineProps<{ modeles: Enregistrement<Parametres>[]; mode: string; json: string; courant: string | null }>()
const emit = defineEmits<{
  charger: [Enregistrement<Parametres>]; supprimer: [string]; enregistrer: []; dupliquer: []; nouveau: []
  glb: []; telechargerJson: []; appliquer: [string]; copier: []
}>()
const texte = ref(props.json)
const ouvert = ref(false)
watch(() => props.json, (j) => { if (!ouvert.value) texte.value = j })
function fichier(e: Event) {
  const f = (e.target as HTMLInputElement).files?.[0]
  if (f) f.text().then((t) => emit('appliquer', t))
  ;(e.target as HTMLInputElement).value = ''
}
const date = (s: string) => s ? new Date(s).toLocaleString('fr-FR', { dateStyle: 'short', timeStyle: 'short' }) : ''
</script>

<template>
  <div class="panneau">
    <details open>
      <summary>Modèles enregistrés</summary>
      <p class="aide">{{ mode === 'partage' ? 'Enregistrés avec la page : retrouvés sur tous vos appareils, et lisibles par Claude.' : 'Enregistrés dans ce navigateur uniquement.' }}</p>
      <div class="ligne">
        <button class="bouton plein" @click="emit('enregistrer')">Enregistrer</button>
        <button class="bouton" @click="emit('dupliquer')">Enregistrer une copie</button>
        <button class="bouton" @click="emit('nouveau')">Nouveau modèle</button>
      </div>
      <ul class="liste">
        <li v-if="!modeles.length" class="aide">Aucun modèle enregistré pour l'instant.</li>
        <li v-for="m in modeles" :key="m.id" :class="{ actif: m.id === courant }">
          <button class="nom" @click="emit('charger', m)">{{ m.name }}<small>{{ date(m.updatedAt) }}</small></button>
          <button class="lien" @click="emit('supprimer', m.id)">Supprimer</button>
        </li>
      </ul>
    </details>
    <details open>
      <summary>Export pour Godot</summary>
      <p class="aide">Le .zip contient le .glb (à glisser dans le projet Godot) et le fichier de paramètres .json.</p>
      <div class="ligne">
        <button class="bouton plein" @click="emit('glb')">Exporter .glb (zip)</button>
        <button class="bouton" @click="emit('telechargerJson')">Télécharger le .json</button>
        <label class="bouton">Importer un .json<input type="file" accept=".json,application/json" hidden @change="fichier" /></label>
      </div>
    </details>
    <details @toggle="ouvert = ($event.target as HTMLDetailsElement).open">
      <summary>Paramètres JSON</summary>
      <textarea v-model="texte" spellcheck="false" aria-label="Paramètres JSON" />
      <div class="ligne">
        <button class="bouton" @click="emit('copier')">Copier le JSON</button>
        <button class="bouton plein" @click="emit('appliquer', texte)">Appliquer ce JSON</button>
      </div>
    </details>
  </div>
</template>

<style scoped>
.aide { font-size: 14px; color: var(--ink2); margin: 0 0 8px; }
.liste { list-style: none; margin: 8px 0 0; padding: 0; }
.liste li { display: flex; align-items: center; gap: 8px; border-bottom: 1px solid var(--line); }
.liste li.actif .nom { font-weight: 700; }
.nom { flex: 1; text-align: left; background: none; border: 0; color: var(--ink); font: inherit; padding: 10px 2px; cursor: pointer; display: flex; justify-content: space-between; gap: 8px; }
.nom small { color: var(--ink2); }
textarea { width: 100%; min-height: 320px; font: 12px/1.4 ui-monospace, Menlo, monospace; padding: 8px; border: 1px solid var(--line); border-radius: 8px; background: var(--field); color: var(--ink); }
</style>
```

### `configurateur/src/composants/PanneauForme.vue`

5234 octets.

```vue
<script setup lang="ts">
import Curseur from './Curseur.vue'
import type { Parametres } from '../modele/parametres'
const p = defineModel<Parametres>({ required: true })

function ajouterEssieu() {
  const dernier = p.value.axles[0]
  p.value.axles.splice(1, 0, { ...dernier, id: 'F' + (p.value.axles.filter((a) => a.id.startsWith('F')).length + 1), y: dernier.y + 0.72 })
}
</script>

<template>
  <div class="panneau">
    <details open>
      <summary>Châssis</summary>
      <Curseur label="Demi-largeur" v-model="p.chassis.width" :min="0.28" :max="0.48" />
      <Curseur label="Hauteur du cockpit" v-model="p.chassis.height" :min="0.5" :max="0.8" />
    </details>
    <details open>
      <summary>Nez</summary>
      <Curseur label="Longueur" v-model="p.nose.length" :min="0.8" :max="1.8" />
      <Curseur label="Hauteur de la pointe" v-model="p.nose.tipHeight" :min="0.1" :max="0.45" />
      <Curseur label="Largeur de la pointe" v-model="p.nose.tipWidth" :min="0.03" :max="0.3" />
      <Curseur label="Pointe détachable" v-model="p.nose.coneLength" :min="0.1" :max="0.6" />
    </details>
    <details open>
      <summary>Aileron avant</summary>
      <Curseur label="Envergure" v-model="p.frontWing.span" :min="1.2" :max="2.0" />
      <Curseur label="Corde" v-model="p.frontWing.chord" :min="0.2" :max="0.55" />
      <Curseur label="Garde au sol" v-model="p.frontWing.height" :min="0.04" :max="0.3" />
      <Curseur label="Volets" v-model="p.frontWing.flaps" :min="0" :max="3" :step="1" unite="" />
      <Curseur label="Angle des volets" v-model="p.frontWing.flapAngle" :min="0" :max="40" :step="1" unite="°" />
      <Curseur label="Hauteur des dérives" v-model="p.frontWing.endplateHeight" :min="0.08" :max="0.4" />
    </details>
    <details open>
      <summary>Aileron arrière</summary>
      <Curseur label="Hauteur" v-model="p.rearWing.height" :min="0.55" :max="1.05" />
      <Curseur label="Envergure" v-model="p.rearWing.span" :min="0.6" :max="1.3" />
      <Curseur label="Corde" v-model="p.rearWing.chord" :min="0.15" :max="0.45" />
      <Curseur label="Volets" v-model="p.rearWing.flaps" :min="0" :max="3" :step="1" unite="" />
      <Curseur label="Angle des volets" v-model="p.rearWing.flapAngle" :min="0" :max="40" :step="1" unite="°" />
      <Curseur label="Longueur des dérives" v-model="p.rearWing.endplateLength" :min="0.3" :max="0.9" />
      <label class="case"><input type="checkbox" v-model="p.rearWing.beamWing" /> Beam wing (petit aileron bas)</label>
    </details>
    <details>
      <summary>Pontons</summary>
      <Curseur label="Largeur (bord ext.)" v-model="p.sidepods.width" :min="0.5" :max="0.95" />
      <Curseur label="Hauteur" v-model="p.sidepods.height" :min="0.3" :max="0.6" />
      <Curseur label="Début" v-model="p.sidepods.frontY" :min="-1.0" :max="0.2" />
      <Curseur label="Fin" v-model="p.sidepods.rearY" :min="0.8" :max="1.9" />
      <Curseur label="Creux sous l'entrée" v-model="p.sidepods.undercut" :min="0" :max="1" unite="" />
    </details>
    <details>
      <summary>Capot, arceau, fond</summary>
      <Curseur label="Hauteur du capot" v-model="p.engineCover.height" :min="0.6" :max="1.0" />
      <label class="case"><input type="checkbox" v-model="p.engineCover.fin" /> Aileron de requin</label>
      <Curseur label="Hauteur de l'arceau" v-model="p.airbox.height" :min="0.8" :max="1.15" />
      <label class="case">Style
        <select v-model="p.airbox.style"><option value="airbox">Prise d'air</option><option value="hoop">Arceau fin</option></select>
      </label>
      <Curseur label="Largeur du fond" v-model="p.floor.width" :min="0.5" :max="0.9" />
      <Curseur label="Hauteur du diffuseur" v-model="p.floor.diffuserHeight" :min="0.05" :max="0.3" />
    </details>
    <details>
      <summary>Essieux et roues ({{ p.axles.length * 2 }} roues)</summary>
      <div v-for="(a, i) in p.axles" :key="i" class="essieu">
        <div class="ligne"><b>Essieu {{ a.id }}</b>
          <label class="case"><input type="checkbox" v-model="a.steer" /> directeur</label>
          <label class="case"><input type="checkbox" v-model="a.driven" /> moteur</label>
          <button v-if="p.axles.length > 2" class="lien" @click="p.axles.splice(i, 1)">Retirer</button>
        </div>
        <Curseur label="Position" v-model="a.y" :min="-2.4" :max="2.4" />
        <Curseur label="Voie" v-model="a.track" :min="1.2" :max="1.9" />
        <Curseur label="Rayon" v-model="a.radius" :min="0.2" :max="0.45" :step="0.005" />
        <Curseur label="Largeur pneu" v-model="a.width" :min="0.15" :max="0.5" />
      </div>
      <button class="bouton" @click="ajouterEssieu">Ajouter un essieu avant (six roues)</button>
      <Curseur label="Segments de roue" v-model="p.options.wheelSegments" :min="8" :max="24" :step="1" unite="" />
    </details>
    <details>
      <summary>Éléments optionnels</summary>
      <label class="case"><input type="checkbox" v-model="p.options.mirrors" /> Rétroviseurs</label>
      <label class="case"><input type="checkbox" v-model="p.options.deflectors" /> Déflecteurs</label>
      <label class="case"><input type="checkbox" v-model="p.options.driver" /> Pilote</label>
    </details>
  </div>
</template>
```

### `configurateur/src/composants/PanneauLivree.vue`

4999 octets.

```vue
<script setup lang="ts">
import { ref } from 'vue'
import { EMPLACEMENTS, NOMS_EMPLACEMENTS, PALETTES, ZONES, type Palette, type Parametres, type Zone, type Emplacement } from '../modele/parametres'
import type { Enregistrement } from '../plateforme'

const p = defineModel<Parametres>({ required: true })
defineProps<{ palettes: Enregistrement<Palette>[] }>()
const emit = defineEmits<{ enregistrer: [Palette]; supprimer: [string] }>()
const nom = ref('')

function appliquer(pal: Palette) {
  p.value.palette = { name: pal.name, colors: { ...p.value.palette.colors, ...pal.colors } }
}
const groupes = [...new Set(PALETTES.map((x) => x.groupe ?? ''))].map((g) => ({ g, l: PALETTES.filter((x) => (x.groupe ?? '') === g) }))
function enregistrer() {
  const n = nom.value.trim() || p.value.palette.name || 'Ma palette'
  emit('enregistrer', { name: n, colors: { ...p.value.palette.colors } })
  nom.value = ''
}
const PEINTURES: Emplacement[] = ['primary', 'secondary', 'accent']
function melanger() {
  for (const k of Object.keys(ZONES) as Zone[]) {
    if (['floor', 'rims', 'helmet', 'rearWingBeam', 'deflectors'].includes(k)) continue
    p.value.livery[k] = PEINTURES[Math.floor(Math.random() * 3)]
  }
}
const swatch = (c: Record<string, string>) => ['primary', 'secondary', 'accent'].map((k) => c[k])
</script>

<template>
  <div class="panneau">
    <details open>
      <summary>Palettes</summary>
      <template v-for="gr in groupes" :key="gr.g">
        <h3>{{ gr.g }}</h3>
        <div class="palettes">
          <button v-for="pal in gr.l" :key="pal.name" class="palette" :class="{ actif: p.palette.name === pal.name }" @click="appliquer(pal)" :title="'Appliquer ' + pal.name">
            <span class="nuancier"><i v-for="(c, i) in swatch(pal.colors)" :key="i" :style="{ background: c }" /></span>{{ pal.name }}
          </button>
        </div>
      </template>
      <h3 v-if="palettes.length">Mes palettes</h3>
      <div class="palettes">
        <span v-for="e in palettes" :key="e.id" class="palette perso">
          <button class="palette" @click="appliquer(e.data)">
            <span class="nuancier"><i v-for="(c, i) in swatch(e.data.colors)" :key="i" :style="{ background: c }" /></span>{{ e.name }}
          </button>
          <button class="lien" :aria-label="'Supprimer ' + e.name" @click="emit('supprimer', e.id)">×</button>
        </span>
      </div>
      <div class="ligne">
        <input class="champ" v-model="nom" placeholder="Nom de la palette" aria-label="Nom de la palette" @keydown.enter="enregistrer" />
        <button class="bouton" @click="enregistrer">Enregistrer la palette</button>
      </div>
    </details>
    <details open>
      <summary>Couleurs (une couleur = un matériau dans Godot)</summary>
      <div class="couleurs">
        <label v-for="e in EMPLACEMENTS" :key="e" class="couleur">
          <input type="color" v-model="p.palette.colors[e]" />
          <span>{{ NOMS_EMPLACEMENTS[e] }}</span>
        </label>
      </div>
    </details>
    <details open>
      <summary>Zones de livrée</summary>
      <div class="ligne"><button class="bouton" @click="melanger">Mélanger les zones</button></div>
      <label v-for="(nomZone, k) in ZONES" :key="k" class="zone">
        <span class="pastille" :style="{ background: p.palette.colors[p.livery[k as Zone]] }" />
        <span>{{ nomZone }}</span>
        <select v-model="p.livery[k as Zone]">
          <option v-for="e in EMPLACEMENTS" :key="e" :value="e">{{ NOMS_EMPLACEMENTS[e] }}</option>
        </select>
      </label>
    </details>
  </div>
</template>

<style scoped>
.palettes { display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 10px; }
.palette { display: inline-flex; align-items: center; gap: 8px; min-height: 40px; padding: 4px 10px 4px 6px; border: 1px solid var(--line); border-radius: 999px; background: var(--field); color: var(--ink); font: inherit; font-size: 14px; cursor: pointer; }
.palette:hover { border-color: var(--ink2); }
.palette.actif { border-color: var(--accent); box-shadow: inset 0 0 0 1px var(--accent); }
h3 { font-size: 13px; font-weight: 600; color: var(--ink2); margin: 8px 0 6px; }
.perso { padding: 0; border: 0; gap: 0; }
.nuancier { display: inline-flex; }
.nuancier i { width: 14px; height: 28px; display: block; }
.nuancier i:first-child { border-radius: 14px 0 0 14px; }
.nuancier i:last-child { border-radius: 0 14px 14px 0; box-shadow: inset -1px 0 0 #0002; }
.couleurs { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 6px 12px; }
.couleur { display: flex; align-items: center; gap: 8px; font-size: 14px; }
.couleur input { width: 44px; height: 34px; padding: 0; border: 1px solid var(--line); border-radius: 6px; background: none; }
.zone { display: grid; grid-template-columns: 18px minmax(0, 1fr) 11em; align-items: center; gap: 10px; padding: 3px 0; font-size: 14px; }
.pastille { width: 18px; height: 18px; border-radius: 50%; box-shadow: inset 0 0 0 1px #0003; }
</style>
```

### `configurateur/src/env.d.ts`

143 octets.

```ts
declare module '*.vue' {
  import type { DefineComponent } from 'vue'
  const c: DefineComponent<object, object, unknown>
  export default c
}
```

### `configurateur/src/main.ts`

111 octets.

```ts
import { createApp } from 'vue'
import App from './App.vue'
import './style.css'

createApp(App).mount('#app')
```

### `configurateur/src/modele/export.ts`

427 octets.

```ts
import type * as THREE from 'three'
import { GLTFExporter } from 'three/examples/jsm/exporters/GLTFExporter.js'

/** Exporte la voiture en .glb (binaire). Les userData deviennent des "extras" glTF. */
export function exporterGlb(racine: THREE.Object3D): Promise<ArrayBuffer> {
  return new Promise((ok, ko) => {
    new GLTFExporter().parse(racine, (r) => ok(r as ArrayBuffer), ko, { binary: true, onlyVisible: false })
  })
}
```

### `configurateur/src/modele/generateur.ts`

19262 octets.

```ts
import * as THREE from 'three'
import { Constructeur, versThree, type V3 } from './maillage'
import {
  EMPLACEMENTS, MATERIAUX, type Emplacement, type Essieu, type Parametres,
  type TypePiece, type Zone,
} from './parametres'

// Générateur de monoplace : Parametres -> THREE.Group nommé "Car".
// Chaque pièce est un nœud séparé, enfant de la pièce qui la porte, avec son
// origine sur son point d'attache. Les métadonnées (userData) partent dans les
// "extras" du glTF.

const RUGOSITE: Record<Emplacement, [number, number]> = {
  primary: [0.45, 0], secondary: [0.45, 0], accent: [0.45, 0], carbon: [0.6, 0],
  rim: [0.35, 0.6], tyre: [0.9, 0], suspension: [0.5, 0.2], helmet: [0.3, 0],
  visor: [0.1, 0.3], dark: [0.85, 0],
}

export function materiaux(p: Parametres): Record<Emplacement, THREE.MeshStandardMaterial> {
  const m = {} as Record<Emplacement, THREE.MeshStandardMaterial>
  for (const e of EMPLACEMENTS) {
    const [roughness, metalness] = RUGOSITE[e]
    m[e] = new THREE.MeshStandardMaterial({
      name: MATERIAUX[e], color: new THREE.Color(p.palette.colors[e]),
      roughness, metalness, flatShading: true,
    })
  }
  return m
}

// Sections de la monocoque : (y, demi-largeur, bas, haut), pour largeur 0.38 / hauteur 0.64.
const MONO = [
  [-1.50, 0.150, 0.14, 0.48], [-1.10, 0.200, 0.10, 0.57], [-0.65, 0.270, 0.07, 0.64],
  [-0.20, 0.340, 0.06, 0.58], [0.30, 0.380, 0.06, 0.60], [0.60, 0.370, 0.06, 0.66],
]

const lerp = (a: number, b: number, t: number) => a + (b - a) * t

/** Section octogonale symétrique. */
function oct(y: number, hw: number, zb: number, zt: number): V3[] {
  const h = zt - zb
  return [
    [-hw * 0.7, y, zb], [hw * 0.7, y, zb], [hw, y, zb + h * 0.22], [hw, y, zt - h * 0.3],
    [hw * 0.6, y, zt], [-hw * 0.6, y, zt], [-hw, y, zt - h * 0.3], [-hw, y, zb + h * 0.22],
  ]
}

/** Profil d'aile (losange) en (y, z), depuis le bord d'attaque. */
function profil(le: [number, number], corde: number, angleDeg: number) {
  const a = (angleDeg * Math.PI) / 180
  const d = [Math.cos(a), Math.sin(a)], n = [-Math.sin(a), Math.cos(a)]
  const pt = (u: number, v: number): [number, number] =>
    [le[0] + d[0] * u * corde + n[0] * v * corde, le[1] + d[1] * u * corde + n[1] * v * corde]
  return { le, top: pt(0.35, 0.07), te: pt(1, 0), bot: pt(0.4, -0.035) }
}
type Profil = ReturnType<typeof profil>
const anneauProfil = (x: number, f: Profil): V3[] =>
  [f.le, f.top, f.te, f.bot].map(([y, z]) => [x, y, z] as V3)

export interface ResultatGeneration {
  racine: THREE.Group
  triangles: number
  pieces: number
}

export function generer(p: Parametres): ResultatGeneration {
  const mats = materiaux(p)
  const L = p.livery
  const z = (zone: Zone): Emplacement => L[zone]
  const origines = new Map<THREE.Object3D, V3>()
  let triangles = 0, pieces = 0

  const racine = new THREE.Group()
  racine.name = 'Car'
  origines.set(racine, [0, 0, 0])

  const sw = p.chassis.width / 0.38, sh = p.chassis.height / 0.64
  const mono = MONO.map(([y, hw, zb, zt]) => [y, hw * sw, zb, zt * sh] as const)
  const monoA = (y: number) => {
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

  function piece(nom: string, type: TypePiece, c: Constructeur | null, origine: V3,
    parent: THREE.Object3D, extra: Record<string, unknown> = {}): THREE.Object3D {
    let obj: THREE.Object3D
    if (c && c.faces.length) {
      const { geometrie, slots } = c.geometrie(origine)
      obj = new THREE.Mesh(geometrie, slots.map((s) => mats[s]))
      triangles += c.triangles
    } else {
      obj = new THREE.Group()
    }
    obj.name = nom
    const po = origines.get(parent)!
    obj.position.copy(versThree([origine[0] - po[0], origine[1] - po[1], origine[2] - po[2]]))
    obj.userData = { part: type, attach_to: parent === racine ? '' : parent.name, ...p.breakage[type], ...extra }
    origines.set(obj, origine)
    parent.add(obj)
    pieces++
    return obj
  }

  // --- Monocoque, cockpit, pilote --------------------------------------------
  let c = new Constructeur()
  c.loft(mono.map(([y, hw, zb, zt]) => oct(y, hw, zb, zt)), z('monocoque'), 'carbon', 'carbon')
  const monocoque = piece('Monocoque', 'monocoque', c, [0, -0.4, 0.3], racine)

  c = new Constructeur()
  const cockpitY = [-0.55, -0.2, 0.25]
  c.loft(cockpitY.map((y) => {
    const s = monoA(y), w = s.hw * 0.55
    return [[-w, y, s.zt - 0.03], [w, y, s.zt - 0.03], [w, y, s.zt + 0.006], [-w, y, s.zt + 0.006]] as V3[]
  }), 'dark', 'dark', 'dark')
  const cockpit = piece('Cockpit', 'cockpit', c, [0, -0.15, monoA(-0.15).zt], monocoque)

  if (p.options.driver) {
    c = new Constructeur()
    const r = 0.13, ct: V3 = [0, -0.05, monoA(-0.05).zt + 0.08]
    const lat = 5, lon = 8
    const anneaux: V3[][] = []
    for (let i = 1; i < lat; i++) {
      const a = (Math.PI * i) / lat
      anneaux.push(Array.from({ length: lon }, (_, j) => [
        ct[0] + r * Math.sin(a) * Math.cos((2 * Math.PI * j) / lon),
        ct[1] + r * Math.sin(a) * Math.sin((2 * Math.PI * j) / lon),
        ct[2] + r * Math.cos(a)] as V3))
    }
    // anneau 1 -> 2 : bande du casque
    for (let i = 0; i + 1 < anneaux.length; i++) {
      c.loft([anneaux[i], anneaux[i + 1]], i === 1 ? z('helmetStripe') : z('helmet'), null, null, { interieur: ct })
    }
    const top: V3 = [ct[0], ct[1], ct[2] + r], bas: V3 = [ct[0], ct[1], ct[2] - r]
    for (let j = 0; j < lon; j++) {
      const k = (j + 1) % lon
      c.face([top, anneaux[0][j], anneaux[0][k]], z('helmet'), ct)
      c.face([bas, anneaux[lat - 2][k], anneaux[lat - 2][j]], z('helmet'), ct)
    }
    c.boite([0, ct[1] - r * 0.92, ct[2] + 0.01], [0.15, 0.03, 0.05], 'visor')
    piece('Driver', 'driver', c, [0, ct[1], ct[2] - 0.11], cockpit)
  }

  // --- Nez et pointe ------------------------------------------------------------
  const n = p.nose
  const yRoot = mono[0][0], yTip = yRoot - n.length
  const yCone = Math.min(yTip + n.coneLength, yRoot - 0.1)
  const racineNez = { hw: mono[0][1], zb: mono[0][2], zt: mono[0][3] }
  const pointe = { hw: n.tipWidth / 2, zb: n.tipHeight - 0.03, zt: n.tipHeight + 0.03 }
  const nezA = (y: number) => {
    const t = (yRoot - y) / (yRoot - yTip)
    return { hw: lerp(racineNez.hw, pointe.hw, t), zb: lerp(racineNez.zb, pointe.zb, t), zt: lerp(racineNez.zt, pointe.zt, t) }
  }
  const secNez = (y: number) => { const s = nezA(y); return oct(y, s.hw, s.zb, s.zt) }
  c = new Constructeur()
  c.loft([secNez(yCone), secNez((yCone + yRoot) / 2), secNez(yRoot)], z('noseBody'), null, 'carbon')
  const nez = piece('Nose', 'nose', c, [0, yRoot, (racineNez.zb + racineNez.zt) / 2], monocoque)
  c = new Constructeur()
  c.loft([secNez(yTip), secNez(yCone)], z('noseCone'), z('noseCone'), 'carbon')
  const sc = nezA(yCone)
  piece('NoseCone', 'nose_cone', c, [0, yCone, (sc.zb + sc.zt) / 2], nez)

  // --- Aileron avant --------------------------------------------------------------
  const fw = p.frontWing
  const yLe = yTip - 0.12
  const principal = profil([yLe, fw.height], fw.chord, 4)
  const volets: Profil[] = []
  let prec = principal, cordePrec = fw.chord
  for (let i = 0; i < fw.flaps; i++) {
    const cf = fw.chord * 0.55 * Math.pow(0.85, i)
    const v = profil([prec.te[0] - 0.12 * cordePrec, prec.te[1] + 0.035], cf, fw.flapAngle * (1 + i * 0.8))
    volets.push(v); prec = v; cordePrec = cf
  }
  const yP = Math.min(yCone + 0.12, yRoot - 0.05)
  const zP = nezA(yP).zb
  c = new Constructeur()
  for (const s of [-1, 1]) {
    c.poutre([s * 0.045, yP, zP + 0.01], [s * 0.07, yLe + fw.chord * 0.35, fw.height + 0.03], 0.018, 0.06, 'carbon')
  }
  const aileronAV = piece('FrontWing', 'front_wing', c, [0, yP, zP], nez)
  const demi = fw.span / 2
  const yFin = Math.max(principal.te[0], ...volets.map((v) => v.te[0])) + 0.03
  for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
    c = new Constructeur()
    c.loft([anneauProfil(0, principal), anneauProfil(s * demi, principal)], z('frontWingMain'), z('frontWingMain'), z('frontWingMain'))
    const plan = piece(`FrontWing_Main_${cote}`, 'front_wing_main', c, [s * 0.06, yLe + fw.chord * 0.4, fw.height], aileronAV, { side: cote })
    volets.forEach((v, i) => {
      c = new Constructeur()
      c.loft([anneauProfil(s * 0.12, v), anneauProfil(s * (demi - 0.01), v)], z('frontWingFlaps'), z('frontWingFlaps'), z('frontWingFlaps'))
      piece(`FrontWing_Flap_${cote}${i + 1}`, 'front_wing_flap', c, [s * 0.12, v.le[0], v.le[1]], plan, { side: cote, index: i + 1 })
    })
    c = new Constructeur()
    const zb = fw.height - 0.05
    c.plaque(s * (demi + 0.01), 0.02, [[yLe - 0.02, zb], [yFin, zb], [yFin, zb + fw.endplateHeight], [yLe + 0.06, zb + fw.endplateHeight * 0.8]], z('frontWingEndplates'))
    piece(`FrontWing_Endplate_${cote}`, 'front_wing_endplate', c, [s * (demi + 0.01), yLe + fw.chord / 2, fw.height], plan, { side: cote })
  }

  // --- Boîte de vitesses et aileron arrière ---------------------------------------
  c = new Constructeur()
  c.boite([0, yR + 0.12, 0.29], [0.22, 0.56, 0.24], 'carbon')
  const boite = piece('Gearbox', 'gearbox', c, [0, yR - 0.15, 0.29], monocoque)

  const rw = p.rearWing
  const leAR: [number, number] = [yR + 0.18, rw.height]
  const plAR = profil(leAR, rw.chord, 8)
  const volAR: Profil[] = []
  prec = plAR; cordePrec = rw.chord
  for (let i = 0; i < rw.flaps; i++) {
    const cf = rw.chord * 0.6 * Math.pow(0.85, i)
    const v = profil([prec.te[0] - 0.1 * cordePrec, prec.te[1] + 0.03], cf, 8 + rw.flapAngle * (1 + i * 0.6))
    volAR.push(v); prec = v; cordePrec = cf
  }
  const yMat = leAR[0] + rw.chord * 0.4
  c = new Constructeur()
  c.boite([0, yMat, (0.41 + rw.height) / 2], [0.03, 0.14, rw.height - 0.41], 'carbon')
  const aileronAR = piece('RearWing', 'rear_wing', c, [0, yMat, 0.41], boite)
  const demiAR = rw.span / 2
  c = new Constructeur()
  c.loft([anneauProfil(-demiAR, plAR), anneauProfil(demiAR, plAR)], z('rearWingMain'), z('rearWingMain'), z('rearWingMain'))
  const planAR = piece('RearWing_Main', 'rear_wing_main', c, [0, yMat, rw.height], aileronAR)
  volAR.forEach((v, i) => {
    c = new Constructeur()
    c.loft([anneauProfil(-demiAR, v), anneauProfil(demiAR, v)], z('rearWingFlaps'), z('rearWingFlaps'), z('rearWingFlaps'))
    piece(`RearWing_Flap_${i + 1}`, 'rear_wing_flap', c, [0, v.le[0], v.le[1]], planAR, { index: i + 1 })
  })
  const zHaut = Math.max(plAR.top[1], ...volAR.map((v) => Math.max(v.te[1], v.top[1]))) + 0.04
  const yDeb = leAR[0] - 0.03, yFinAR = Math.max(leAR[0] - 0.03 + rw.endplateLength, prec.te[0] + 0.02)
  for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
    c = new Constructeur()
    c.plaque(s * (demiAR + 0.0125), 0.025, [[yDeb, 0.30], [yFinAR, 0.30], [yFinAR, zHaut], [yDeb, zHaut - 0.03]], z('rearWingEndplates'))
    piece(`RearWing_Endplate_${cote}`, 'rear_wing_endplate', c, [s * (demiAR + 0.0125), yMat, rw.height], planAR, { side: cote })
  }
  if (rw.beamWing) {
    c = new Constructeur()
    const bw = profil([yR + 0.26, 0.40], 0.24, 10)
    c.loft([anneauProfil(-demiAR, bw), anneauProfil(demiAR, bw)], z('rearWingBeam'), z('rearWingBeam'), z('rearWingBeam'))
    piece('RearWing_Beam', 'rear_wing_beam', c, [0, yR + 0.3, 0.41], aileronAR)
  }

  // --- Capot moteur, aileron de requin, arceau ----------------------------------
  const ec = p.engineCover
  const y0 = 0.5, y3 = yR + 0.15
  const secCapot = [
    [y0, 0.36 * sw, 0.12, ec.height], [lerp(y0, y3, 0.3), 0.30 * sw, 0.14, ec.height - 0.12],
    [lerp(y0, y3, 0.65), 0.20, 0.16, ec.height - 0.28], [y3, 0.11, 0.18, 0.42],
  ] as const
  const hautCapot = (y: number) => {
    for (let i = 0; i + 1 < secCapot.length; i++) {
      const a = secCapot[i], b = secCapot[i + 1]
      if (y >= a[0] && y <= b[0]) return lerp(a[3], b[3], (y - a[0]) / (b[0] - a[0]))
    }
    return 0.42
  }
  c = new Constructeur()
  c.loft(secCapot.map(([y, hw, zb, zt]) => oct(y, hw, zb, zt)), z('engineCover'), 'carbon', 'carbon')
  const capot = piece('EngineCover', 'engine_cover', c, [0, 0.55, 0.45], monocoque)
  if (ec.fin) {
    const ya = secCapot[1][0], yb = y3 - 0.1
    c = new Constructeur()
    c.plaque(0, 0.012, [[ya, hautCapot(ya) - 0.02], [yb, hautCapot(yb) - 0.02], [yb, hautCapot(yb) + 0.22], [ya + 0.15, hautCapot(ya) + 0.06]], z('engineFin'))
    piece('EngineFin', 'engine_fin', c, [0, ya, hautCapot(ya)], capot)
  }

  const ab = p.airbox, zbA = 0.58 * sh
  const secA = ab.style === 'airbox'
    ? [[0.12, 0.10, ab.height], [0.30, 0.14, ab.height - 0.01], [0.56, 0.16, ab.height - 0.10]]
    : [[0.20, 0.05, ab.height], [0.34, 0.07, ab.height - 0.02], [0.56, 0.10, ab.height - 0.12]]
  c = new Constructeur()
  c.loft(secA.map(([y, hw, zt]) => oct(y, hw, zbA, zt)), z('airbox'), ab.style === 'airbox' ? 'dark' : z('airbox'), z('airbox'))
  piece('RollHoop', 'roll_hoop', c, [0, 0.3, zbA], monocoque)

  // --- Pontons ----------------------------------------------------------------
  const sp = p.sidepods
  const xiA = (y: number) => (y <= mono[mono.length - 1][0] ? monoA(y).hw * 0.8 : 0.2)
  for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
    const anneau = (y: number, xo: number, zb: number, zt: number, xi = xiA(y)): V3[] => {
      const ch = Math.min(0.12, (xo - xi) * 0.4, (zt - zb) * 0.4)
      const pts: [number, number][] = [[xi, zb], [xo - 0.04, zb], [xo, zb + 0.04], [xo, zt - ch], [xo - ch, zt], [xi, zt]]
      return pts.map(([x, zz]) => [s * x, y, zz] as V3)
    }
    const W = sp.width, H = sp.height, yf = sp.frontY, yr = sp.rearY
    c = new Constructeur()
    c.loft([
      anneau(yf, W - 0.02, 0.08 + sp.undercut * 0.14, H - 0.02),
      anneau(yf + 0.2, W, 0.07 + sp.undercut * 0.10, H),
      anneau(lerp(yf, yr, 0.55), W - 0.05, 0.07, H - 0.03),
      anneau(yr - 0.4, 0.30 + (W - 0.30) * 0.5, 0.09, H * 0.73),
      anneau(yr, 0.28, 0.12, 0.25, 0.2),
    ], (seg) => (seg === 3 || seg === 4 ? z('sidepodTops') : z('sidepods')), 'dark', 'carbon')
    piece(`Sidepod_${cote}`, 'sidepod', c, [s * 0.3, 0.2, 0.27], monocoque, { side: cote })
  }

  // --- Fond plat et diffuseur ----------------------------------------------------------
  const fl = p.floor, ep = 0.02
  const anneauFond = (y: number, hw: number, zz: number): V3[] => [[-hw, y, zz], [hw, y, zz], [hw, y, zz + ep], [-hw, y, zz + ep]]
  c = new Constructeur()
  c.loft([anneauFond(-0.75, 0.25, 0.03), anneauFond(-0.45, fl.width, 0.03), anneauFond(yR - 0.5, fl.width, 0.03),
    anneauFond(yR - 0.25, fl.width * 0.7, 0.03), anneauFond(yR - 0.1, 0.5, 0.03)], z('floor'), z('floor'), z('floor'))
  const fond = piece('Floor', 'floor', c, [0, 0.4, 0.04], monocoque)
  c = new Constructeur()
  c.loft([anneauFond(yR - 0.1, 0.5, 0.03), anneauFond(yR + 0.05, 0.5, 0.045), anneauFond(yR + 0.35, 0.5, fl.diffuserHeight)],
    z('floor'), z('floor'), z('floor'))
  piece('Diffuser', 'diffuser', c, [0, yR - 0.1, 0.04], fond)

  // --- Déflecteurs et rétroviseurs ------------------------------------------------------
  for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
    if (p.options.deflectors) {
      c = new Constructeur()
      const xi = monoA(-1.0).hw * 0.9, xd = 0.46
      c.poutre([s * xi, -1.0, 0.2], [s * xd, -1.0, 0.2], 0.02, 0.02, 'carbon')
      c.plaque(s * xd, 0.015, [[-1.3, 0.06], [-0.8, 0.06], [-0.8, 0.34], [-1.12, 0.3]], z('deflectors'))
      piece(`Deflector_${cote}`, 'deflector', c, [s * xi, -1.0, 0.2], monocoque, { side: cote })
    }
    if (p.options.mirrors) {
      const sm = monoA(-0.52)
      const pied: V3 = [s * sm.hw * 0.75, -0.52, sm.zt - 0.03]
      c = new Constructeur()
      c.poutre(pied, [s * (sm.hw * 0.75 + 0.16), -0.56, sm.zt + 0.05], 0.015, 0.015, 'carbon')
      c.boite([s * (sm.hw * 0.75 + 0.19), -0.56, sm.zt + 0.06], [0.11, 0.03, 0.05], z('mirrors'))
      piece(`Mirror_${cote}`, 'mirror', c, pied, monocoque, { side: cote })
    }
  }

  // --- Suspensions et roues --------------------------------------------------------------
  for (const essieu of p.axles) {
    for (const [s, cote] of [[1, 'L'], [-1, 'R']] as const) {
      coin(essieu, s, cote)
    }
  }

  function coin(e: Essieu, s: number, cote: string) {
    const r = e.radius, y = e.y, id = `${e.id}_${cote}`
    const xIn = s * 0.12, xOut = s * (e.track / 2 - e.width / 2 + 0.02)
    const avant = e.y < 0
    const support = avant ? monocoque : boite
    const susp = piece(`Suspension_${id}`, 'suspension', null, [xIn, y, 0.31], support, { axle: e.id, side: cote })
    for (const [nom, zi, zo] of [['Lower', 0.22, r - 0.11], ['Upper', 0.40, r + 0.11]] as const) {
      c = new Constructeur()
      c.poutre([xIn, y - 0.22, zi], [xOut, y, zo], 0.028, 0.017, 'suspension')
      c.poutre([xIn, y + 0.22, zi], [xOut, y, zo], 0.028, 0.017, 'suspension')
      piece(`Wishbone_${nom}_${id}`, 'wishbone', c, [xIn, y, zi], susp, { axle: e.id, side: cote })
    }
    c = new Constructeur()
    c.poutre([s * 0.14, y + 0.05, 0.46], [xOut * 0.97, y + 0.02, r - 0.09], 0.022, 0.022, 'suspension')
    piece(`Pushrod_${id}`, 'pushrod', c, [s * 0.14, y + 0.05, 0.46], susp, { axle: e.id, side: cote })
    c = new Constructeur()
    const xU = xOut + s * 0.02
    c.boite([xU, y, r], [0.04, 0.09, 0.26], 'suspension')
    const montant = piece(`Upright_${id}`, 'upright', c, [xU, y, r], susp, { axle: e.id, side: cote, steer: e.steer })

    // Roue : origine sur l'axe, rotation autour de X.
    const nSeg = Math.max(8, Math.round(p.options.wheelSegments))
    const cx = s * e.track / 2, hw = e.width / 2, rr = r * 0.6, retrait = 0.035
    const ct: V3 = [cx, y, r]
    const anneau = (x: number, rad: number): V3[] => Array.from({ length: nSeg }, (_, i) =>
      [cx + x, y + rad * Math.cos((2 * Math.PI * i) / nSeg), r + rad * Math.sin((2 * Math.PI * i) / nSeg)] as V3)
    c = new Constructeur()
    c.loft([anneau(hw, rr), anneau(hw, r), anneau(-hw, r), anneau(-hw, rr)], 'tyre', null, null, { interieur: ct })
    for (const [x, sg] of [[hw, -1], [-hw, 1]]) {
      c.loft([anneau(x, rr), anneau(x + sg * retrait, rr)], z('rims'), null, null, { interieur: ct, inverser: true })
      c.face(anneau(x + sg * retrait, rr), z('rims'), ct)
    }
    piece(`Wheel_${id}`, 'wheel', c, ct, montant, {
      axle: e.id, side: cote, radius: r, width: e.width, steer: e.steer, driven: e.driven,
    })
  }

  const ysTri = p.axles.map((a) => a.y)
  racine.userData = {
    format: p.format, name: p.name,
    wheelbase_m: +(Math.max(...ysTri) - Math.min(...ysTri)).toFixed(3),
    axles: p.axles.map((a) => a.id), front: '+Z', left: '+X',
    params_json: JSON.stringify(p),
  }
  return { racine, triangles, pieces }
}

/** Dimensions hors tout (m) dans le repère Three.js. */
export function dimensions(racine: THREE.Object3D) {
  const b = new THREE.Box3().setFromObject(racine)
  const t = b.getSize(new THREE.Vector3())
  return { longueur: t.z, largeur: t.x, hauteur: t.y }
}
```

### `configurateur/src/modele/maillage.ts`

5106 octets.

```ts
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
```

### `configurateur/src/modele/parametres.ts`

11486 octets.

```ts
// Description complète d'une monoplace : ce fichier JSON est la source unique.
// L'application le modifie, Claude peut l'écrire, et le générateur le transforme
// en scène Three.js puis en .glb pour Godot.

export const VERSION_FORMAT = 2

/** Emplacements de couleur de la palette. Un emplacement = un matériau dans le .glb. */
export const EMPLACEMENTS = [
  'primary', 'secondary', 'accent', 'carbon', 'rim', 'tyre',
  'suspension', 'helmet', 'visor', 'dark',
] as const
export type Emplacement = typeof EMPLACEMENTS[number]

export const NOMS_EMPLACEMENTS: Record<Emplacement, string> = {
  primary: 'Principale', secondary: 'Secondaire', accent: 'Accent',
  carbon: 'Carbone', rim: 'Jantes', tyre: 'Pneus', suspension: 'Suspension',
  helmet: 'Casque', visor: 'Visière', dark: 'Prises d\'air / cockpit',
}

/** Nom du matériau exporté pour chaque emplacement (à cibler dans Godot). */
export const MATERIAUX: Record<Emplacement, string> = {
  primary: 'Team_Primary', secondary: 'Team_Secondary', accent: 'Team_Accent',
  carbon: 'Carbon', rim: 'Rim', tyre: 'Tyre', suspension: 'Suspension',
  helmet: 'Helmet', visor: 'Visor', dark: 'Dark',
}

/** Zones de livrée : chaque zone choisit un emplacement de la palette. */
export const ZONES = {
  monocoque: 'Monocoque',
  noseBody: 'Nez',
  noseCone: 'Pointe du nez',
  frontWingMain: 'Aileron AV : plan principal',
  frontWingFlaps: 'Aileron AV : volets',
  frontWingEndplates: 'Aileron AV : dérives',
  rearWingMain: 'Aileron AR : plan principal',
  rearWingFlaps: 'Aileron AR : volets',
  rearWingEndplates: 'Aileron AR : dérives',
  rearWingBeam: 'Aileron AR : beam wing',
  sidepods: 'Pontons',
  sidepodTops: 'Dessus des pontons',
  engineCover: 'Capot moteur',
  engineFin: 'Aileron de requin',
  airbox: 'Prise d\'air / arceau',
  mirrors: 'Rétroviseurs',
  deflectors: 'Déflecteurs',
  floor: 'Fond plat',
  helmet: 'Casque',
  helmetStripe: 'Bande du casque',
  rims: 'Jantes',
} as const
export type Zone = keyof typeof ZONES

/** Types de pièces : chaque type a ses réglages de casse. */
export const TYPES_PIECES = {
  monocoque: 'Monocoque',
  cockpit: 'Cockpit',
  driver: 'Pilote',
  mirror: 'Rétroviseur',
  deflector: 'Déflecteur',
  nose: 'Nez',
  nose_cone: 'Pointe du nez',
  front_wing: 'Aileron AV (pylônes)',
  front_wing_main: 'Aileron AV : demi-plan',
  front_wing_flap: 'Aileron AV : volet',
  front_wing_endplate: 'Aileron AV : dérive',
  sidepod: 'Ponton',
  roll_hoop: 'Arceau / prise d\'air',
  engine_cover: 'Capot moteur',
  engine_fin: 'Aileron de requin',
  floor: 'Fond plat',
  diffuser: 'Diffuseur',
  gearbox: 'Boîte de vitesses',
  rear_wing: 'Aileron AR (mât)',
  rear_wing_main: 'Aileron AR : plan principal',
  rear_wing_flap: 'Aileron AR : volet',
  rear_wing_endplate: 'Aileron AR : dérive',
  rear_wing_beam: 'Aileron AR : beam wing',
  suspension: 'Suspension (coin)',
  wishbone: 'Triangle de suspension',
  pushrod: 'Biellette',
  upright: 'Porte-moyeu',
  wheel: 'Roue',
} as const
export type TypePiece = keyof typeof TYPES_PIECES

export interface ReglageCasse {
  /** La pièce peut se casser. */
  breakable: boolean
  /** La pièce peut se détacher et tomber sur la piste. */
  detachable: boolean
  /** Points de vie (choc absorbé avant casse). */
  health: number
  /** Masse indicative en kg (débris). */
  mass_kg: number
  /** Part de l'appui aérodynamique perdue si la pièce manque (0 à 1). */
  aero_loss: number
  /** Nombre de débris générés à la casse (indication pour le jeu). */
  debris: number
}

export interface Essieu {
  id: string          // "F", "R", ou "F2" pour une six-roues
  y: number           // position longitudinale en m (négatif = avant)
  track: number       // voie (entraxe des roues) en m
  radius: number      // rayon de roue en m
  width: number       // largeur de pneu en m
  steer: boolean
  driven: boolean
}

export interface Parametres {
  format: number
  name: string
  axles: Essieu[]
  chassis: { width: number; height: number }
  nose: { length: number; tipHeight: number; tipWidth: number; coneLength: number }
  frontWing: { span: number; chord: number; height: number; flaps: number; flapAngle: number; endplateHeight: number }
  rearWing: { height: number; span: number; chord: number; flaps: number; flapAngle: number; endplateLength: number; beamWing: boolean }
  sidepods: { width: number; height: number; frontY: number; rearY: number; undercut: number }
  engineCover: { height: number; fin: boolean }
  airbox: { height: number; style: 'airbox' | 'hoop' }
  floor: { width: number; diffuserHeight: number }
  options: { mirrors: boolean; deflectors: boolean; driver: boolean; wheelSegments: number }
  palette: { name: string; colors: Record<Emplacement, string> }
  livery: Record<Zone, Emplacement>
  breakage: Record<TypePiece, ReglageCasse>
}

const casse = (breakable: boolean, detachable: boolean, health: number,
  mass_kg: number, aero_loss = 0, debris = 0): ReglageCasse =>
  ({ breakable, detachable, health, mass_kg, aero_loss, debris })

export const CASSE_DEFAUT: Record<TypePiece, ReglageCasse> = {
  monocoque: casse(false, false, 1000, 60),
  cockpit: casse(false, false, 1000, 1),
  driver: casse(false, false, 1000, 5),
  mirror: casse(true, true, 10, 0.5, 0, 2),
  deflector: casse(true, true, 25, 1.5, 0.03, 3),
  nose: casse(true, true, 120, 6, 0.05, 4),
  nose_cone: casse(true, true, 40, 2, 0.01, 4),
  front_wing: casse(true, true, 80, 2, 0.05, 2),
  front_wing_main: casse(true, true, 50, 2.5, 0.12, 4),
  front_wing_flap: casse(true, true, 20, 0.8, 0.04, 2),
  front_wing_endplate: casse(true, true, 15, 0.6, 0.02, 2),
  sidepod: casse(true, true, 90, 10, 0.02, 5),
  roll_hoop: casse(false, false, 500, 4),
  engine_cover: casse(true, true, 60, 6, 0.02, 4),
  engine_fin: casse(true, true, 15, 0.5, 0, 2),
  floor: casse(true, false, 200, 14, 0.15, 6),
  diffuser: casse(true, true, 60, 4, 0.12, 4),
  gearbox: casse(false, false, 400, 40),
  rear_wing: casse(true, true, 100, 3, 0.10, 3),
  rear_wing_main: casse(true, true, 60, 3, 0.15, 4),
  rear_wing_flap: casse(true, true, 30, 1, 0.06, 2),
  rear_wing_endplate: casse(true, true, 25, 1.2, 0.03, 2),
  rear_wing_beam: casse(true, true, 30, 1, 0.03, 2),
  suspension: casse(true, true, 150, 0, 0, 0),
  wishbone: casse(true, true, 60, 1.5, 0, 2),
  pushrod: casse(true, true, 40, 0.6, 0, 1),
  upright: casse(true, true, 120, 3, 0, 1),
  wheel: casse(false, true, 200, 12, 0, 0),
}

export const LIVREE_DEFAUT: Record<Zone, Emplacement> = {
  monocoque: 'primary', noseBody: 'primary', noseCone: 'secondary',
  frontWingMain: 'secondary', frontWingFlaps: 'secondary', frontWingEndplates: 'primary',
  rearWingMain: 'secondary', rearWingFlaps: 'secondary', rearWingEndplates: 'primary',
  rearWingBeam: 'carbon', sidepods: 'primary', sidepodTops: 'accent',
  engineCover: 'primary', engineFin: 'secondary', airbox: 'secondary',
  mirrors: 'primary', deflectors: 'carbon', floor: 'carbon',
  helmet: 'helmet', helmetStripe: 'secondary', rims: 'rim',
}

export interface Palette { name: string; colors: Record<Emplacement, string>; groupe?: string }

const base = { carbon: '#1b1c1f', rim: '#8c9096', tyre: '#101010', suspension: '#2c2e33', visor: '#11161d', dark: '#08090a' }

/** Palettes d'origine (couleurs originales, aucune écurie réelle). */
const pal = (groupe: string, name: string, primary: string, secondary: string, accent: string, extra: Partial<Record<Emplacement, string>> = {}): Palette =>
  ({ groupe, name, colors: { ...base, primary, secondary, accent, helmet: accent, ...extra } })
const G1 = 'Originales', G3 = 'Trois couleurs', GC = 'Classiques (1 ou 2 couleurs)'

/** Palettes fournies : couleurs seules, noms évocateurs, aucune écurie, marque ni sponsor réels. */
export const PALETTES: Palette[] = [
  pal(G1, 'Lagune', '#0a7a80', '#f7c21a', '#f4f4f0'),
  pal(G1, 'Braise', '#7a1023', '#d9a441', '#efe6d2'),
  pal(G1, 'Glacier', '#eef1f5', '#3fa9f5', '#0d2a4a', { helmet: '#3fa9f5' }),
  pal(G1, 'Sapin', '#0f4d2e', '#e8e1c9', '#c2402b', { helmet: '#e8e1c9' }),
  pal(G1, 'Nuit', '#15161a', '#e0287d', '#2bd4e0', { carbon: '#2a2b30' }),
  pal(G1, 'Agrume', '#f2711c', '#2b2d33', '#ffffff'),
  // Trois couleurs
  pal(G3, 'Tricolore', '#1d3f8f', '#f4f4f0', '#d22b2b'),
  pal(G3, 'Récif', '#14a3a8', '#ff6f59', '#f2e3c6'),
  pal(G3, 'Aurore', '#4b2a7b', '#ff5fa2', '#ffd23f'),
  pal(G3, 'Désert', '#c8742c', '#1c2541', '#efe2c2'),
  pal(G3, 'Néon', '#111114', '#b6f23a', '#7b2ff7', { carbon: '#26272c' }),
  pal(G3, 'Riviera', '#f4f4f0', '#1aa6b7', '#f2a33a'),
  // Classiques : les grandes couleurs de la course automobile
  pal(GC, 'Rouge course italien', '#c8102e', '#c8102e', '#8e0b20', { helmet: '#ffd100' }),
  pal(GC, 'Vert anglais', '#0b3d2e', '#0b3d2e', '#e8e1c9', { helmet: '#e8e1c9' }),
  pal(GC, 'Bleu de France', '#1f4fa3', '#1f4fa3', '#f4f4f0'),
  pal(GC, 'Flèche d\'argent', '#c3c7cc', '#c3c7cc', '#2b2d33', { helmet: '#f4f4f0' }),
  pal(GC, 'Papaye', '#ff8000', '#ff8000', '#1d1f24'),
  pal(GC, 'Noir et or', '#121212', '#c9a227', '#c9a227', { carbon: '#262626', rim: '#c9a227' }),
  pal(GC, 'Rouge et blanc', '#f4f4f0', '#d0021b', '#d0021b'),
  pal(GC, 'Blanc et rouge soleil', '#f4f4f0', '#c8102e', '#f4f4f0', { helmet: '#c8102e' }),
  pal(GC, 'Ciel et orange', '#8fc6e8', '#f28c28', '#f28c28'),
  pal(GC, 'Bleu nuit et jaune', '#0b2a6f', '#ffd200', '#ffd200'),
  pal(GC, 'Vert et or', '#0a7a3e', '#ffcc00', '#ffcc00'),
  pal(GC, 'Noir intégral', '#141416', '#141416', '#3a3b40', { carbon: '#26272b', rim: '#3a3b40', helmet: '#141416' }),
]

export function parametresDefaut(): Parametres {
  return {
    format: VERSION_FORMAT,
    name: 'Prototype 01',
    axles: [
      { id: 'F', y: -1.80, track: 1.62, radius: 0.330, width: 0.30, steer: true, driven: false },
      { id: 'R', y: 1.80, track: 1.56, radius: 0.345, width: 0.40, steer: false, driven: true },
    ],
    chassis: { width: 0.38, height: 0.64 },
    nose: { length: 1.36, tipHeight: 0.245, tipWidth: 0.08, coneLength: 0.30 },
    frontWing: { span: 1.73, chord: 0.36, height: 0.09, flaps: 1, flapAngle: 18, endplateHeight: 0.26 },
    rearWing: { height: 0.78, span: 0.98, chord: 0.28, flaps: 1, flapAngle: 14, endplateLength: 0.56, beamWing: true },
    sidepods: { width: 0.76, height: 0.48, frontY: -0.45, rearY: 1.50, undercut: 0.2 },
    engineCover: { height: 0.86, fin: false },
    airbox: { height: 0.98, style: 'airbox' },
    floor: { width: 0.72, diffuserHeight: 0.17 },
    options: { mirrors: true, deflectors: true, driver: true, wheelSegments: 14 },
    palette: structuredClone(PALETTES[0]),
    livery: { ...LIVREE_DEFAUT },
    breakage: structuredClone(CASSE_DEFAUT),
  }
}

/** Complète un JSON partiel ou ancien avec les valeurs par défaut. */
export function normaliser(entree: unknown): Parametres {
  const d = parametresDefaut()
  const e = (entree && typeof entree === 'object' ? entree : {}) as Record<string, any>
  const fusion = (a: any, b: any): any => {
    if (b === undefined || b === null) return a
    if (Array.isArray(a)) return Array.isArray(b) ? b : a
    if (typeof a === 'object' && a !== null) {
      const r: any = { ...a }
      if (typeof b !== 'object') return a
      for (const k of Object.keys(b)) r[k] = k in a ? fusion(a[k], b[k]) : b[k]
      return r
    }
    return typeof b === typeof a ? b : a
  }
  const p = fusion(d, e) as Parametres
  p.format = VERSION_FORMAT
  if (!p.axles.length) p.axles = d.axles
  return p
}
```

---

*Fin de la partie 5 sur 7. Il reste des parties : la rubrique 5 continue en partie 6.*
