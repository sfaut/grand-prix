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
