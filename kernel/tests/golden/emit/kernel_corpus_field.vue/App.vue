<script setup>
import { reactive } from "vue";

const state = reactive({
  works: [{key: "a", note: "Colour study, three fields", txt: "Blue Red and Purple"}, {key: "b", note: "Editorial layout for a printed run", txt: "Long Format"}, {key: "c", note: "Identity and motion for a record label", txt: "Signal"}],
});
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
    <span style="color:var(--ink-100);font:var(--type-4)">Blue Red and Purple</span>
    <span style="color:var(--ink-70);font:var(--type-1)">A field of colour, three at a time.</span>
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups)">
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--blue-70);padding:var(--space-between-sections);border-radius:var(--radius-m)">
        <span style="color:var(--paper-0);font:var(--type-3)">Blue</span>
        <span style="color:var(--paper-0);font:var(--type-_1)">First field</span>
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--red-60);padding:var(--space-between-sections);border-radius:var(--radius-m)">
        <span style="color:var(--paper-0);font:var(--type-3)">Red</span>
        <span style="color:var(--paper-0);font:var(--type-_1)">Second field</span>
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--blue-80);padding:var(--space-between-sections);border-radius:var(--radius-m)">
        <span style="color:var(--paper-0);font:var(--type-3)">Purple</span>
        <span style="color:var(--paper-0);font:var(--type-_1)">Third field</span>
      </div>
    </div>
    <span style="color:var(--ink-100);font:var(--type-2)">Works</span>
    <div>
      <div v-for="item in state.works" :key="item.key">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro);background-color:var(--paper-20);padding:var(--space-group-pad);border-radius:var(--radius-m)">
          <span style="color:var(--ink-100);font:var(--type-2)">{{ item.txt }}</span>
          <span style="color:var(--ink-70);font:var(--type-0)">{{ item.note }}</span>
        </div>
      </div>
    </div>
    <span style="color:var(--ink-50);font:var(--type-_1)">Built in Valoric</span>
  </div>
</template>
