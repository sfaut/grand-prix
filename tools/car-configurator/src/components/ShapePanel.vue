<script setup lang="ts">
import SliderField from './SliderField.vue'
import type { Parameters } from '../model/parameters'
const p = defineModel<Parameters>({ required: true })

function addAxle() {
  const first = p.value.axles[0]
  p.value.axles.splice(1, 0, { ...first, id: 'F' + (p.value.axles.filter((a) => a.id.startsWith('F')).length + 1), y: first.y + 0.72 })
}
</script>

<template>
  <div class="panel">
    <details open>
      <summary>Chassis</summary>
      <SliderField label="Half-width" v-model="p.chassis.width" :min="0.28" :max="0.48" />
      <SliderField label="Cockpit height" v-model="p.chassis.height" :min="0.5" :max="0.8" />
    </details>
    <details open>
      <summary>Nose</summary>
      <SliderField label="Length" v-model="p.nose.length" :min="0.8" :max="1.8" />
      <SliderField label="Tip height" v-model="p.nose.tipHeight" :min="0.1" :max="0.45" />
      <SliderField label="Tip width" v-model="p.nose.tipWidth" :min="0.03" :max="0.3" />
      <SliderField label="Detachable cone" v-model="p.nose.coneLength" :min="0.1" :max="0.6" />
    </details>
    <details open>
      <summary>Front wing</summary>
      <SliderField label="Span" v-model="p.frontWing.span" :min="1.2" :max="2.0" />
      <SliderField label="Chord" v-model="p.frontWing.chord" :min="0.2" :max="0.55" />
      <SliderField label="Ground clearance" v-model="p.frontWing.height" :min="0.04" :max="0.3" />
      <SliderField label="Flaps" v-model="p.frontWing.flaps" :min="0" :max="3" :step="1" unit="" />
      <SliderField label="Flap angle" v-model="p.frontWing.flapAngle" :min="0" :max="40" :step="1" unit="°" />
      <SliderField label="Endplate height" v-model="p.frontWing.endplateHeight" :min="0.08" :max="0.4" />
    </details>
    <details open>
      <summary>Rear wing</summary>
      <SliderField label="Height" v-model="p.rearWing.height" :min="0.55" :max="1.05" />
      <SliderField label="Span" v-model="p.rearWing.span" :min="0.6" :max="1.3" />
      <SliderField label="Chord" v-model="p.rearWing.chord" :min="0.15" :max="0.45" />
      <SliderField label="Flaps" v-model="p.rearWing.flaps" :min="0" :max="3" :step="1" unit="" />
      <SliderField label="Flap angle" v-model="p.rearWing.flapAngle" :min="0" :max="40" :step="1" unit="°" />
      <SliderField label="Endplate length" v-model="p.rearWing.endplateLength" :min="0.3" :max="0.9" />
      <label class="checkbox"><input type="checkbox" v-model="p.rearWing.beamWing" /> Beam wing (small lower wing)</label>
    </details>
    <details>
      <summary>Sidepods</summary>
      <SliderField label="Width (outer edge)" v-model="p.sidepods.width" :min="0.5" :max="0.95" />
      <SliderField label="Height" v-model="p.sidepods.height" :min="0.3" :max="0.6" />
      <SliderField label="Start" v-model="p.sidepods.frontY" :min="-1.0" :max="0.2" />
      <SliderField label="End" v-model="p.sidepods.rearY" :min="0.8" :max="1.9" />
      <SliderField label="Inlet undercut" v-model="p.sidepods.undercut" :min="0" :max="1" unit="" />
    </details>
    <details>
      <summary>Engine cover, roll hoop, floor</summary>
      <SliderField label="Engine cover height" v-model="p.engineCover.height" :min="0.6" :max="1.0" />
      <label class="checkbox"><input type="checkbox" v-model="p.engineCover.fin" /> Shark fin</label>
      <SliderField label="Roll hoop height" v-model="p.airbox.height" :min="0.8" :max="1.15" />
      <label class="checkbox">Style
        <select v-model="p.airbox.style"><option value="airbox">Airbox</option><option value="hoop">Thin hoop</option></select>
      </label>
      <SliderField label="Floor width" v-model="p.floor.width" :min="0.5" :max="0.9" />
      <SliderField label="Diffuser height" v-model="p.floor.diffuserHeight" :min="0.05" :max="0.3" />
    </details>
    <details>
      <summary>Axles and wheels ({{ p.axles.length * 2 }} wheels)</summary>
      <div v-for="(a, i) in p.axles" :key="i" class="axle">
        <div class="row"><b>Axle {{ a.id }}</b>
          <label class="checkbox"><input type="checkbox" v-model="a.steer" /> steering</label>
          <label class="checkbox"><input type="checkbox" v-model="a.driven" /> driven</label>
          <button v-if="p.axles.length > 2" class="link" @click="p.axles.splice(i, 1)">Remove</button>
        </div>
        <SliderField label="Position" v-model="a.y" :min="-2.4" :max="2.4" />
        <SliderField label="Track" v-model="a.track" :min="1.2" :max="1.9" />
        <SliderField label="Radius" v-model="a.radius" :min="0.2" :max="0.45" :step="0.005" />
        <SliderField label="Tyre width" v-model="a.width" :min="0.15" :max="0.5" />
      </div>
      <button class="button" @click="addAxle">Add a front axle (six wheels)</button>
      <SliderField label="Wheel segments" v-model="p.options.wheelSegments" :min="8" :max="24" :step="1" unit="" />
    </details>
    <details>
      <summary>Optional elements</summary>
      <label class="checkbox"><input type="checkbox" v-model="p.options.mirrors" /> Mirrors</label>
      <label class="checkbox"><input type="checkbox" v-model="p.options.deflectors" /> Deflectors</label>
      <label class="checkbox"><input type="checkbox" v-model="p.options.driver" /> Driver</label>
    </details>
  </div>
</template>
