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
    <span>Menu</span>
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
      <button type="button" @click="on_gofile">File</button>
      <button type="button" @click="on_goedit">Edit</button>
      <button type="button" @click="on_goview">View</button>
    </div>
    <div>
      <div v-for="item in state.items" :key="item.key">
        <span>{{ item.label.toUpperCase() }}</span>
      </div>
    </div>
    <div>
      <div v-if="state.at === &quot;file&quot;">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <span>File</span>
        </div>
      </div>
      <div v-if="state.at === &quot;edit&quot;">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <span>Edit</span>
        </div>
      </div>
      <div v-if="state.at === &quot;view&quot;">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <span>View</span>
        </div>
      </div>
    </div>
  </div>
</template>
