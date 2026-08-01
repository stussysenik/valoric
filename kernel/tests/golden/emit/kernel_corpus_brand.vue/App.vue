<script setup>
import { reactive } from "vue";

const state = reactive({
  proj: [{key: "a", note: "2024 — ongoing", txt: "Archive"}, {key: "b", note: "Commissions and collaborations", txt: "Studio"}, {key: "c", note: "Everything else", txt: "Index"}],
});
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-10);max-width:var(--measure-text);padding:var(--space-page);margin-inline:auto">
    <span style="color:var(--ink-100);font:var(--type-3)">Studio</span>
    <span style="color:var(--ink-70);font:var(--type-1)">Design and software, made in one place.</span>
    <div>
      <div v-for="item in state.proj" :key="item.key">
        <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups);padding:var(--space-within-group)">
          <span style="color:var(--ink-100);font:var(--type-0)">{{ item.txt.toUpperCase() }}</span>
          <span style="color:var(--ink-50);font:var(--type-mono0)">{{ item.note }}</span>
        </div>
      </div>
    </div>
    <span style="color:var(--ink-70);font:var(--type-mono0)">hello@studio</span>
  </div>
</template>
