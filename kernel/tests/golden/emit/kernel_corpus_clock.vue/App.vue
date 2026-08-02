<script setup>
import { reactive } from "vue";

const state = reactive({
  count: 0,
  t: 114,
});

function on_inc() {
  state.count = state.count + 1;
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <data>{{ String(state.t) }}</data>
    <button type="button" @click="on_inc">+1</button>
  </div>
</template>
