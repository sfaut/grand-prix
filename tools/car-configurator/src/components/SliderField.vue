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
.slider { display: grid; grid-template-columns: minmax(0, 9.5em) minmax(0, 1fr) 6.2em; align-items: center; gap: 0.625rem; padding: 3px 0; font-size: 0.875rem; }
.name { color: var(--ink2); }
input[type=range] { width: 100%; accent-color: var(--accent); height: 1.75rem; }
.val { display: flex; align-items: center; gap: 3px; }
.val input { width: 100%; font: inherit; font-variant-numeric: tabular-nums; padding: 0.25rem 0.375rem; border: 1px solid var(--line); border-radius: 0.375rem; background: var(--field); color: var(--ink); text-align: right; }
small { color: var(--ink2); font-size: 0.75rem; min-width: 1.4em; }
</style>
