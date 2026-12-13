<script setup lang="ts">
import { computed, onMounted, reactive, ref, shallowRef, watch } from 'vue'
import { zipSync, strToU8 } from 'fflate'
import { generate, dimensions } from './model/generator'
import { exportGlb } from './model/export'
import { normalize, defaultParameters, PART_TYPES, type Palette, type Parameters, type PartType } from './model/parameters'
import { Viewer, type View } from './viewer'
import { RecordStore, download, newId, type StoredRecord } from './platform'
import ShapePanel from './components/ShapePanel.vue'
import LiveryPanel from './components/LiveryPanel.vue'
import BreakagePanel from './components/BreakagePanel.vue'
import FilesPanel from './components/FilesPanel.vue'

const DRAFT = 'gp-configurator:draft'
function readDraft(): Parameters {
  try { const b = localStorage.getItem(DRAFT); if (b) return normalize(JSON.parse(b)) } catch { /* ignore */ }
  return defaultParameters()
}

const p = ref<Parameters>(readDraft())
const tab = ref<'shape' | 'livery' | 'breakage' | 'files'>('shape')
const host = ref<HTMLElement>()
const viewer = shallowRef<Viewer>()
const stats = reactive({ parts: 0, triangles: 0, length: 0, width: 0, height: 0 })
const exploded = ref(false)
const grid = ref(true)
const selection = ref<string | null>(null)
const hidden = ref<string[]>([])
const message = ref('')
const store = new RecordStore()
const mode = ref<'shared' | 'local'>('local')
const cars = ref<StoredRecord<Parameters>[]>([])
const palettes = ref<StoredRecord<Palette>[]>([])
const current = ref<string | null>(null)
let root: ReturnType<typeof generate>['root'] | null = null

// --- History (undo / redo) --------------------------------------------------------
const past: string[] = [], future: string[] = []
let last = JSON.stringify(p.value), timer = 0, restoring = false
watch(p, () => {
  schedule()
  try { localStorage.setItem(DRAFT, JSON.stringify(p.value)) } catch { /* ignore */ }
  if (restoring) { restoring = false; last = JSON.stringify(p.value); return }
  clearTimeout(timer)
  timer = window.setTimeout(() => {
    const j = JSON.stringify(p.value)
    if (j !== last) { past.push(last); future.length = 0; last = j; if (past.length > 100) past.shift() }
  }, 350)
}, { deep: true })
const pastCount = ref(0), futureCount = ref(0)
const count = () => { pastCount.value = past.length; futureCount.value = future.length }
setInterval(count, 400)
function restore(j: string) { restoring = true; p.value = JSON.parse(j) }
function undo() { if (past.length) { future.push(last); restore(past.pop()!) } count() }
function redo() { if (future.length) { past.push(last); restore(future.pop()!) } count() }

// --- Reset (undoable with ↶) ------------------------------------------------------
type Scope = 'all' | 'shape' | 'livery' | 'breakage'
const SCOPES: [Scope, string, string][] = [
  ['all', 'Whole car', 'Shape, livery and breakage go back to the default car.'],
  ['shape', 'Shape only', 'Nose, wings, sidepods, axles… Livery and breakage stay as they are.'],
  ['livery', 'Livery only', 'Default palette and color zones.'],
  ['breakage', 'Breakage only', 'Default breakage settings for every part type.'],
]
const dialog = ref(false)
function reset(scope: Scope) {
  const d = defaultParameters(), cur = p.value
  if (scope === 'all') p.value = { ...d, name: cur.name }
  else if (scope === 'livery') p.value = { ...cur, palette: d.palette, livery: d.livery }
  else if (scope === 'breakage') p.value = { ...cur, breakage: d.breakage }
  else p.value = { ...d, name: cur.name, palette: cur.palette, livery: cur.livery, breakage: cur.breakage }
  dialog.value = false
  notify(`${SCOPES.find((x) => x[0] === scope)![1]}: reset to default. ↶ to undo.`)
}

// --- Generation -------------------------------------------------------------------
let scheduled = false
function schedule() { if (!scheduled) { scheduled = true; requestAnimationFrame(rebuild) } }
function rebuild() {
  scheduled = false
  const r = generate(p.value)
  root = r.root
  viewer.value?.setCar(r.root)
  r.root.updateMatrixWorld(true)
  const d = dimensions(r.root)
  Object.assign(stats, { parts: r.parts, triangles: r.triangles, ...d })
}

const selectedPart = computed(() => {
  const o = selection.value ? root?.getObjectByName(selection.value) : null
  return o ? { name: o.name, type: o.userData.part as PartType, attachedTo: String(o.userData.attach_to || '') } : null
})

function notify(m: string) { message.value = m; setTimeout(() => { if (message.value === m) message.value = '' }, 4000) }

// --- Files ------------------------------------------------------------------------
const fileName = computed(() => (p.value.name || 'single-seater').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[^\w-]+/g, '-').toLowerCase())
async function exportZip() {
  if (!root) return
  const glb = new Uint8Array(await exportGlb(root))
  const zip = zipSync({ [`${fileName.value}.glb`]: glb, [`${fileName.value}.json`]: strToU8(JSON.stringify(p.value, null, 2)) })
  notify(await download(`${fileName.value}.zip`, new Blob([zip as BlobPart])))
}
async function downloadJson() { notify(await download(`${fileName.value}.json`, JSON.stringify(p.value, null, 2))) }
async function copyJson() {
  try { await navigator.clipboard.writeText(JSON.stringify(p.value, null, 2)); notify('JSON copied.') } catch { notify('Copy refused by the browser.') }
}
function applyJson(t: string) {
  try { p.value = normalize(JSON.parse(t)); notify('Parameters applied.') } catch { notify('Invalid JSON: nothing changed.') }
}
async function refresh() {
  try {
    cars.value = await store.list<Parameters>('cars')
    palettes.value = await store.list<Palette>('palettes')
  } catch { notify('Could not read the saved cars.') }
}
async function save(asCopy = false) {
  const id = asCopy || !current.value ? newId() : current.value
  const name = asCopy ? `${p.value.name} (copy)` : p.value.name
  if (asCopy) p.value.name = name
  try {
    await store.save('cars', { id, name, updatedAt: new Date().toISOString(), data: JSON.parse(JSON.stringify(p.value)) })
    current.value = id
    notify(`"${name}" saved.`)
    await refresh()
  } catch (e: any) { notify(`Could not save (${e?.code ?? 'error'}).`) }
}
function load(m: StoredRecord<Parameters>) { p.value = normalize(m.data); current.value = m.id; notify(`"${m.name}" loaded.`) }
async function remove(col: string, id: string) {
  await store.remove(col, id).catch(() => notify('Could not delete.'))
  if (col === 'cars' && id === current.value) current.value = null
  await refresh()
}
async function savePalette(pal: Palette) {
  await store.save('palettes', { id: newId(), name: pal.name, updatedAt: new Date().toISOString(), data: pal })
    .catch(() => notify('Could not save.'))
  await refresh()
}
function newCar() { p.value = defaultParameters(); current.value = null }

// --- 3D view ----------------------------------------------------------------------
function view(v: View) { viewer.value?.view(v) }
watch(exploded, (v) => viewer.value?.setExplosion(v ? 1 : 0))
watch(grid, (v) => viewer.value?.setGrid(v))
function removePart() {
  if (!selection.value || !viewer.value) return
  viewer.value.hide(selection.value, true)
  hidden.value = viewer.value.hiddenParts
  viewer.value.select(null)
}
function restoreAll() { viewer.value?.showAll(); hidden.value = [] }

onMounted(async () => {
  const v = new Viewer(host.value!)
  const dark = matchMedia('(prefers-color-scheme: dark)')
  const background = () => v.setBackground(getComputedStyle(document.documentElement).getPropertyValue('--sky').trim() || '#c9d3dd')
  background(); dark.addEventListener('change', background)
  new MutationObserver(background).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] })
  v.onSelect = (n) => { selection.value = n }
  viewer.value = v
  rebuild()
  addEventListener('keydown', (e) => {
    if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'z' && !(e.target instanceof HTMLTextAreaElement)) {
      e.preventDefault(); e.shiftKey ? redo() : undo()
    }
  })
  // Hook for automated tools (renders and exports without clicks).
  ;(window as any).gp = {
    setParams: (o: unknown) => { p.value = normalize(o); rebuild() },
    getParams: () => JSON.parse(JSON.stringify(p.value)),
    view: (x: View) => { v.view(x) },
    explode: (x: boolean) => { exploded.value = x },
    exportGlbBase64: async () => {
      const b = new Uint8Array(await exportGlb(root!))
      let s = ''; for (let i = 0; i < b.length; i += 0x8000) s += String.fromCharCode(...b.subarray(i, i + 0x8000))
      return btoa(s)
    },
  }
  mode.value = await store.init()
  await refresh()
})
</script>

<template>
  <div class="app">
    <header>
      <div class="title">
        <h1>Single-seater configurator</h1>
        <input class="car-name" v-model="p.name" aria-label="Car name" />
      </div>
      <div class="stats">
        <span><b>{{ stats.length.toFixed(2) }}</b> × <b>{{ stats.width.toFixed(2) }}</b> × <b>{{ stats.height.toFixed(2) }}</b> m</span>
        <span><b>{{ stats.parts }}</b> parts</span>
        <span><b>{{ stats.triangles }}</b> triangles</span>
      </div>
      <div class="row">
        <button class="button icon" @click="undo" :disabled="!pastCount" title="Undo the last change (Ctrl+Z)" aria-label="Undo the last change">↶</button>
        <button class="button icon" @click="redo" :disabled="!futureCount" title="Redo the undone change (Ctrl+Shift+Z)" aria-label="Redo the undone change">↷</button>
        <button class="button" @click="dialog = true" title="Go back to the default car">Reset…</button>
        <button class="button primary" @click="exportZip">Export .glb</button>
      </div>
    </header>

    <main>
      <section class="scene">
        <div ref="host" class="host" />
        <div class="toolbar">
          <div class="group">
            <button v-for="[k, l] in ([['three-quarter', '3/4 front'], ['rear', '3/4 rear'], ['side', 'Side'], ['top', 'Top'], ['front', 'Front']] as [View, string][])"
              :key="k" class="chip" @click="view(k)">{{ l }}</button>
          </div>
          <div class="group">
            <label class="switch"><input type="checkbox" v-model="exploded" /><span />Exploded view</label>
            <label class="switch"><input type="checkbox" v-model="grid" /><span />0.5 m grid</label>
          </div>
        </div>
        <div v-if="selectedPart" class="card">
          <div class="card-title"><b>{{ selectedPart.name }}</b><button class="link" aria-label="Close" @click="viewer?.select(null)">×</button></div>
          <div class="card-type">{{ PART_TYPES[selectedPart.type] }}<template v-if="selectedPart.attachedTo"> · attached to {{ selectedPart.attachedTo }}</template></div>
          <div class="card-breakage">
            <span>{{ p.breakage[selectedPart.type].breakable ? 'Breakable' : 'Unbreakable' }}</span>
            <span>{{ p.breakage[selectedPart.type].detachable ? 'Detachable' : 'Fixed' }}</span>
            <span>{{ p.breakage[selectedPart.type].health }} HP</span>
            <span>{{ p.breakage[selectedPart.type].mass_kg }} kg</span>
          </div>
          <div class="row">
            <button class="button" @click="removePart">Remove part</button>
            <button class="button" @click="tab = 'breakage'">Breakage settings</button>
          </div>
        </div>
        <button v-if="hidden.length" class="button restore" @click="restoreAll">Restore the {{ hidden.length }} removed parts</button>
        <div v-if="message" class="message" role="status">{{ message }}</div>
        <div v-if="dialog" class="overlay" @click.self="dialog = false" @keydown.esc="dialog = false">
          <div class="dialog" role="dialog" aria-modal="true" aria-labelledby="reset-title">
            <h2 id="reset-title">Go back to the default car?</h2>
            <p>The car name is kept. You can undo with ↶.</p>
            <button v-for="[k, l, d] in SCOPES" :key="k" class="choice" @click="reset(k)"><b>{{ l }}</b><span>{{ d }}</span></button>
            <button class="button" @click="dialog = false">Keep my settings</button>
          </div>
        </div>
      </section>

      <aside>
        <nav class="tabs" role="tablist">
          <button v-for="[k, l] in ([['shape', 'Shape'], ['livery', 'Livery'], ['breakage', 'Breakage'], ['files', 'Files']] as const)" :key="k"
            role="tab" :aria-selected="tab === k" @click="tab = k">{{ l }}</button>
        </nav>
        <div class="content">
          <ShapePanel v-if="tab === 'shape'" v-model="p" />
          <LiveryPanel v-else-if="tab === 'livery'" v-model="p" :palettes="palettes" @save="savePalette" @remove="(id) => remove('palettes', id)" />
          <BreakagePanel v-else-if="tab === 'breakage'" v-model="p" :type="selectedPart?.type ?? null" />
          <FilesPanel v-else :cars="cars" :mode="mode" :json="JSON.stringify(p, null, 2)" :current="current"
            @load="load" @remove="(id) => remove('cars', id)" @save="save()" @duplicate="save(true)"
            @new="newCar" @glb="exportZip" @download-json="downloadJson" @apply="applyJson" @copy="copyJson" />
        </div>
      </aside>
    </main>
  </div>
</template>
