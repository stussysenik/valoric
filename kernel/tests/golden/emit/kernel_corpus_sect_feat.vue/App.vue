<script setup>
import { reactive } from "vue";

const state = reactive({
  parts: [{key: "a", name: "Draw", note: "Shapes, text and frames on one canvas"}, {key: "b", name: "Bind", note: "Values follow the data they came from"}, {key: "c", name: "Ship", note: "One document, every target"}],
});
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-10);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
    <h2 style="color:var(--ink-100);font:var(--type-3)">What it does</h2>
    <div>
      <div v-for="item in state.parts" :key="item.key">
        <li style="display:flex;flex-direction:column;gap:var(--space-within-group);padding:var(--space-within-group)">
          <span style="color:var(--ink-100);font:var(--type-1)">{{ item.name }}</span>
          <small style="color:var(--ink-70);font:var(--type-0)">{{ item.note }}</small>
        </li>
      </div>
    </div>
  </div>
</template>
