<script setup>
import { reactive } from "vue";

const state = reactive({
  plans: [{key: "a", rate: "9", tier: "Solo"}, {key: "b", rate: "29", tier: "Studio"}, {key: "c", rate: "99", tier: "House"}],
});
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
    <span style="color:var(--ink-100);font:var(--type-3)">Plans</span>
    <div>
      <div v-for="item in state.plans" :key="item.key">
        <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups);padding:var(--space-within-group)">
          <span style="color:var(--ink-100);font:var(--type-1)">{{ item.tier }}</span>
          <span style="color:var(--ink-70);font:var(--type-mono0)">{{ item.rate }}</span>
        </div>
      </div>
    </div>
  </div>
</template>
