<script setup>
import { reactive } from "vue";

const state = reactive({
  count: 0,
});

function on_inc() {
  state.count = state.count + 1;
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--semantic-surface-desk);padding:var(--space-group-pad);border-radius:var(--radius-s)">
    <span style="color:var(--semantic-text-primary);font:var(--type-0)">{{ String(state.count) }}</span>
    <button type="button" @click="on_inc" style="background-color:var(--semantic-grammar-soft);transition-duration:var(--motion-fast);transition-timing-function:var(--motion-ease);font:var(--type-1)">+1</button>
  </div>
</template>
