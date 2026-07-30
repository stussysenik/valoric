<script setup>
import { reactive } from "vue";

const state = reactive({
  s: "hi",
  n: 7,
  b: true,
});

function on_put() {
  state.s = "x";
}

function on_tog() {
  state.b = !state.b;
}

function on_inc() {
  state.n = state.n + 1;
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-sections)">
    <span>{{ state.s }}</span>
    <span>{{ String(state.n) }}</span>
    <button type="button" @click="on_put">{{ state.s.toUpperCase() }}</button>
    <button type="button" @click="on_tog">T</button>
    <button type="button" @click="on_inc">+</button>
    <span>{{ String(state.b) }}</span>
    <input v-model="state.s" placeholder="type" />
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
      <span>deep</span>
    </div>
  </div>
</template>
