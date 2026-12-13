<script setup lang="ts">
import { ref } from 'vue'
import { SLOTS, SLOT_LABELS, PALETTES, ZONES, type Palette, type Parameters, type Zone, type Slot } from '../model/parameters'
import type { StoredRecord } from '../platform'

const p = defineModel<Parameters>({ required: true })
defineProps<{ palettes: StoredRecord<Palette>[] }>()
const emit = defineEmits<{ save: [Palette]; remove: [string] }>()
const name = ref('')

function apply(pal: Palette) {
  p.value.palette = { name: pal.name, colors: { ...p.value.palette.colors, ...pal.colors } }
}
const groups = [...new Set(PALETTES.map((x) => x.group ?? ''))].map((g) => ({ g, l: PALETTES.filter((x) => (x.group ?? '') === g) }))
function save() {
  const n = name.value.trim() || p.value.palette.name || 'My palette'
  emit('save', { name: n, colors: { ...p.value.palette.colors } })
  name.value = ''
}
const PAINTS: Slot[] = ['primary', 'secondary', 'accent']
function shuffle() {
  for (const k of Object.keys(ZONES) as Zone[]) {
    if (['floor', 'rims', 'helmet', 'rearWingBeam', 'deflectors'].includes(k)) continue
    p.value.livery[k] = PAINTS[Math.floor(Math.random() * 3)]
  }
}
const swatch = (c: Record<string, string>) => ['primary', 'secondary', 'accent'].map((k) => c[k])
</script>

<template>
  <div class="panel">
    <details open>
      <summary>Palettes</summary>
      <template v-for="gr in groups" :key="gr.g">
        <h3>{{ gr.g }}</h3>
        <div class="palettes">
          <button v-for="pal in gr.l" :key="pal.name" class="palette" :class="{ active: p.palette.name === pal.name }" @click="apply(pal)" :title="'Apply ' + pal.name">
            <span class="swatch"><i v-for="(c, i) in swatch(pal.colors)" :key="i" :style="{ background: c }" /></span>{{ pal.name }}
          </button>
        </div>
      </template>
      <h3 v-if="palettes.length">My palettes</h3>
      <div class="palettes">
        <span v-for="e in palettes" :key="e.id" class="palette custom">
          <button class="palette" @click="apply(e.data)">
            <span class="swatch"><i v-for="(c, i) in swatch(e.data.colors)" :key="i" :style="{ background: c }" /></span>{{ e.name }}
          </button>
          <button class="link" :aria-label="'Delete ' + e.name" @click="emit('remove', e.id)">×</button>
        </span>
      </div>
      <div class="row">
        <input class="field" v-model="name" placeholder="Palette name" aria-label="Palette name" @keydown.enter="save" />
        <button class="button" @click="save">Save palette</button>
      </div>
    </details>
    <details open>
      <summary>Colors (one color = one material in Godot)</summary>
      <div class="colors">
        <label v-for="s in SLOTS" :key="s" class="color">
          <input type="color" v-model="p.palette.colors[s]" />
          <span>{{ SLOT_LABELS[s] }}</span>
        </label>
      </div>
    </details>
    <details open>
      <summary>Livery zones</summary>
      <div class="row"><button class="button" @click="shuffle">Shuffle zones</button></div>
      <label v-for="(zoneName, k) in ZONES" :key="k" class="zone">
        <span class="dot" :style="{ background: p.palette.colors[p.livery[k as Zone]] }" />
        <span>{{ zoneName }}</span>
        <select v-model="p.livery[k as Zone]">
          <option v-for="s in SLOTS" :key="s" :value="s">{{ SLOT_LABELS[s] }}</option>
        </select>
      </label>
    </details>
  </div>
</template>

<style scoped>
.palettes { display: flex; flex-wrap: wrap; gap: 0.375rem; margin-bottom: 0.625rem; }
.palette { display: inline-flex; align-items: center; gap: 0.5rem; min-height: 2.5rem; padding: 0.25rem 0.625rem 0.25rem 0.375rem; border: 1px solid var(--line); border-radius: 62.4375rem; background: var(--field); color: var(--ink); font: inherit; font-size: 0.875rem; cursor: pointer; }
.palette:hover { border-color: var(--ink2); }
.palette.active { border-color: var(--accent); box-shadow: inset 0 0 0 1px var(--accent); }
h3 { font-size: 0.8125rem; font-weight: 600; color: var(--ink2); margin: 0.5rem 0 0.375rem; }
.custom { padding: 0; border: 0; gap: 0; }
.swatch { display: inline-flex; }
.swatch i { width: 0.875rem; height: 1.75rem; display: block; }
.swatch i:first-child { border-radius: 0.875rem 0 0 0.875rem; }
.swatch i:last-child { border-radius: 0 0.875rem 0.875rem 0; box-shadow: inset -1px 0 0 #0002; }
.colors { display: grid; grid-template-columns: repeat(auto-fill, minmax(9.375rem, 1fr)); gap: 0.375rem 0.75rem; }
.color { display: flex; align-items: center; gap: 0.5rem; font-size: 0.875rem; }
.color input { width: 2.75rem; height: 2.125rem; padding: 0; border: 1px solid var(--line); border-radius: 0.375rem; background: none; }
.zone { display: grid; grid-template-columns: 1.125rem minmax(0, 1fr) 11em; align-items: center; gap: 0.625rem; padding: 3px 0; font-size: 0.875rem; }
.dot { width: 1.125rem; height: 1.125rem; border-radius: 50%; box-shadow: inset 0 0 0 1px #0003; }
</style>
