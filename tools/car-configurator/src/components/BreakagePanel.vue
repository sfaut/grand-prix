<script setup lang="ts">
import { DEFAULT_BREAKAGE, PART_TYPES, type Parameters, type PartType } from '../model/parameters'
const p = defineModel<Parameters>({ required: true })
defineProps<{ type: string | null }>()
const types = Object.keys(PART_TYPES) as PartType[]
function reset() { p.value.breakage = structuredClone(DEFAULT_BREAKAGE) }
</script>

<template>
  <div class="panel">
    <p class="help">Settings per part type, exported in the metadata (extras) of each .glb node. Click a part in the 3D view to highlight its row.</p>
    <div class="scroll">
      <table>
        <thead><tr><th>Part</th><th title="Can break">Breaks</th><th title="Can come off">Detaches</th><th>HP</th><th>kg</th><th title="Share of downforce lost when the part is missing (0 to 1)">Aero</th><th>Debris</th></tr></thead>
        <tbody>
          <tr v-for="t in types" :key="t" :class="{ active: t === type }">
            <td>{{ PART_TYPES[t] }}</td>
            <td><input type="checkbox" v-model="p.breakage[t].breakable" :aria-label="'Breakable: ' + PART_TYPES[t]" /></td>
            <td><input type="checkbox" v-model="p.breakage[t].detachable" :aria-label="'Detachable: ' + PART_TYPES[t]" /></td>
            <td><input type="number" min="0" step="5" v-model.number="p.breakage[t].health" /></td>
            <td><input type="number" min="0" step="0.1" v-model.number="p.breakage[t].mass_kg" /></td>
            <td><input type="number" min="0" max="1" step="0.01" v-model.number="p.breakage[t].aero_loss" /></td>
            <td><input type="number" min="0" step="1" v-model.number="p.breakage[t].debris" /></td>
          </tr>
        </tbody>
      </table>
    </div>
    <button class="button" @click="reset">Back to default values</button>
  </div>
</template>

<style scoped>
table { border-collapse: collapse; width: 100%; font-size: 0.8125rem; }
th { text-align: left; font-weight: 600; color: var(--ink2); padding: 0.375rem 0.25rem; border-bottom: 1px solid var(--line); white-space: nowrap; }
td { padding: 3px 0.25rem; border-bottom: 1px solid var(--line); }
td:first-child { min-width: 8.5em; }
tr.active td { background: var(--accent-soft); }
td input[type=number] { width: 3.9em; font: inherit; padding: 0.25rem; border: 1px solid var(--line); border-radius: 0.3125rem; background: var(--field); color: var(--ink); }
td input[type=checkbox] { width: 1.125rem; height: 1.125rem; accent-color: var(--accent); }
.help { font-size: 0.875rem; color: var(--ink2); margin: 0 0 0.625rem; }
</style>
