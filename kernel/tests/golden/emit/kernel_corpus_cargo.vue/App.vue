<script setup>
import { reactive } from "vue";

const state = reactive({
  none: 0,
});
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-10);max-width:var(--measure-text);padding:var(--space-page);margin-inline:auto">
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group);align-items:center;text-align:center">
      <span style="color:var(--ink-100);font:var(--type-6);font-family:var(--type-serif);font-weight:var(--weight-light)">Studio Cargo</span>
      <span style="color:var(--ink-70);font:var(--type-1);letter-spacing:var(--track-wide)">Design and direction</span>
    </div>
    <span style="color:var(--ink-50);max-width:var(--measure-narrow);align-items:center;text-align:center;font:var(--type-0);margin-inline:auto">Selected projects, organised as a grid of images with notes on process and material.</span>
    <div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:var(--space-between-groups)">
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <img src="https://picsum.photos/400/300?img=1" alt="Field Notes" style="border:var(--stroke-thin) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-m)" />
        <span style="color:var(--ink-100);font:var(--type-0);font-weight:var(--weight-med)">Field Notes</span>
        <span style="color:var(--ink-50);font:var(--type-_1)">Material studies in colour and form</span>
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <img src="https://picsum.photos/400/300?img=2" alt="Signal System" style="border:var(--stroke-thin) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-m)" />
        <span style="color:var(--ink-100);font:var(--type-0);font-weight:var(--weight-med)">Signal System</span>
        <span style="color:var(--ink-50);font:var(--type-_1)">Identity and motion for a record label</span>
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <img src="https://picsum.photos/400/300?img=3" alt="Long Format" style="border:var(--stroke-thin) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-m)" />
        <span style="color:var(--ink-100);font:var(--type-0);font-weight:var(--weight-med)">Long Format</span>
        <span style="color:var(--ink-50);font:var(--type-_1)">Editorial layout for a printed run</span>
      </div>
    </div>
    <span style="color:var(--ink-50);font:var(--type-_1)">Built with Valoric</span>
  </div>
</template>
