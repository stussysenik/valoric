<script setup>
import { computed, reactive } from "vue";

const state = reactive({
  bill: "0",
  rate: 15,
  tip: computed(() => Math.trunc(((/^-?[0-9]+$/.test(state.bill) ? parseInt(state.bill, 10) : 0) * state.rate) / 100)),
  label: computed(() => (String(state.tip) + " (15%)")),
});
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <span>{{ state.label }}</span>
    <span>{{ String(state.tip) }}</span>
    <input v-model="state.bill" placeholder="bill" />
  </div>
</template>
