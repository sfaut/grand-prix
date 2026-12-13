<script setup lang="ts">
const props = withDefaults(defineProps<{ label: string; min: number; max: number; step?: number; unit?: string }>(), { step: 0.01, unit: 'm' })
const v = defineModel<number>({ required: true })
const decimals = Math.max(0, -Math.floor(Math.log10(props.step)))
function onInput(e: Event) {
  const n = parseFloat((e.target as HTMLInputElement).value.replace(',', '.'))
  if (!Number.isNaN(n)) v.value = n
}
</script>

<template>
  <label class="slider">
    <span class="name">{{ label }}</span>
    <input type="range" :min="min" :max="max" :step="step" :value="v" @input="v = +($event.target as HTMLInputElement).value" />
    <span class="val"><input inputmode="decimal" :value="v.toFixed(decimals)" @change="onInput" :aria-label="label" /><small>{{ unit }}</small></span>
  </label>
</template>

<style scoped>
.slider { display: grid; grid-template-columns: minmax(0, 9.5em) minmax(0, 1fr) 6.2em; align-items: center; gap: 10px; padding: 3px 0; font-size: 14px; }
.name { color: var(--ink2); }
input[type=range] { width: 100%; accent-color: var(--accent); height: 28px; }
.val { display: flex; align-items: center; gap: 3px; }
.val input { width: 100%; font: inherit; font-variant-numeric: tabular-nums; padding: 4px 6px; border: 1px solid var(--line); border-radius: 6px; background: var(--field); color: var(--ink); text-align: right; }
small { color: var(--ink2); font-size: 12px; min-width: 1.4em; }
</style>
