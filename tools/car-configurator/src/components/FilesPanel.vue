<script setup lang="ts">
import { ref, watch } from 'vue'
import type { StoredRecord } from '../platform'
import type { Parameters } from '../model/parameters'

const props = defineProps<{ cars: StoredRecord<Parameters>[]; mode: string; json: string; current: string | null }>()
const emit = defineEmits<{
  load: [StoredRecord<Parameters>]; remove: [string]; save: []; duplicate: []; new: []
  glb: []; downloadJson: []; apply: [string]; copy: []
}>()
const text = ref(props.json)
const open = ref(false)
watch(() => props.json, (j) => { if (!open.value) text.value = j })
function onFile(e: Event) {
  const f = (e.target as HTMLInputElement).files?.[0]
  if (f) f.text().then((t) => emit('apply', t))
  ;(e.target as HTMLInputElement).value = ''
}
const date = (s: string) => s ? new Date(s).toLocaleString(undefined, { dateStyle: 'short', timeStyle: 'short' }) : ''
</script>

<template>
  <div class="panel">
    <details open>
      <summary>Saved cars</summary>
      <p class="help">{{ mode === 'shared' ? 'Saved with the page: available on all your devices, and readable by Claude.' : 'Saved in this browser only.' }}</p>
      <div class="row">
        <button class="button primary" @click="emit('save')">Save</button>
        <button class="button" @click="emit('duplicate')">Save a copy</button>
        <button class="button" @click="emit('new')">New car</button>
      </div>
      <ul class="list">
        <li v-if="!cars.length" class="help">No saved car yet.</li>
        <li v-for="m in cars" :key="m.id" :class="{ active: m.id === current }">
          <button class="name" @click="emit('load', m)">{{ m.name }}<small>{{ date(m.updatedAt) }}</small></button>
          <button class="link" @click="emit('remove', m.id)">Delete</button>
        </li>
      </ul>
    </details>
    <details open>
      <summary>Export for Godot</summary>
      <p class="help">The .zip holds the .glb (drop it into the Godot project) and the .json parameter file.</p>
      <div class="row">
        <button class="button primary" @click="emit('glb')">Export .glb (zip)</button>
        <button class="button" @click="emit('downloadJson')">Download the .json</button>
        <label class="button">Import a .json<input type="file" accept=".json,application/json" hidden @change="onFile" /></label>
      </div>
    </details>
    <details @toggle="open = ($event.target as HTMLDetailsElement).open">
      <summary>JSON parameters</summary>
      <textarea v-model="text" spellcheck="false" aria-label="JSON parameters" />
      <div class="row">
        <button class="button" @click="emit('copy')">Copy JSON</button>
        <button class="button primary" @click="emit('apply', text)">Apply this JSON</button>
      </div>
    </details>
  </div>
</template>

<style scoped>
.help { font-size: 0.875rem; color: var(--ink2); margin: 0 0 0.5rem; }
.list { list-style: none; margin: 0.5rem 0 0; padding: 0; }
.list li { display: flex; align-items: center; gap: 0.5rem; border-bottom: 1px solid var(--line); }
.list li.active .name { font-weight: 700; }
.name { flex: 1; text-align: left; background: none; border: 0; color: var(--ink); font: inherit; padding: 0.625rem 2px; cursor: pointer; display: flex; justify-content: space-between; gap: 0.5rem; }
.name small { color: var(--ink2); }
textarea { width: 100%; min-height: 20rem; font: 0.75rem/1.4 ui-monospace, Menlo, monospace; padding: 0.5rem; border: 1px solid var(--line); border-radius: 0.5rem; background: var(--field); color: var(--ink); }
</style>
