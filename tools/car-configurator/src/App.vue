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
