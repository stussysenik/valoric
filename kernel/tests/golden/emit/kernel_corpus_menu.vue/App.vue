<script setup>
import { reactive } from "vue";

const state = reactive({
  at: "file",
  items: [{key: "f1", label: "File"}, {key: "e1", label: "Edit"}, {key: "v1", label: "View"}],
});

function on_gofile() {
  state.at = "file";
}

function on_goedit() {
  state.at = "edit";
}

function on_goview() {
  state.at = "view";
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
    <h1>Menu</h1>
    <nav style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
      <button type="button" @click="on_gofile">File</button>
      <button type="button" @click="on_goedit">Edit</button>
      <button type="button" @click="on_goview">View</button>
    </nav>
    <div>
      <div v-for="item in state.items" :key="item.key">
        <li>{{ item.label.toUpperCase() }}</li>
      </div>
    </div>
    <div>
      <div v-if="state.at === &quot;file&quot;">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <h2>File</h2>
        </div>
      </div>
      <div v-if="state.at === &quot;edit&quot;">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <h2>Edit</h2>
        </div>
      </div>
      <div v-if="state.at === &quot;view&quot;">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <h2>View</h2>
        </div>
      </div>
    </div>
  </div>
</template>
