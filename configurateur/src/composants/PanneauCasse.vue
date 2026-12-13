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
