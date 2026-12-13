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
