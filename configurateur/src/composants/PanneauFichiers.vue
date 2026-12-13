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
