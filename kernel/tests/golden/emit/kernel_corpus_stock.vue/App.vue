<script setup>
import { computed, reactive } from "vue";

const state = reactive({
  at: "list",
  draft: "",
  seq: 1,
  items: [{key: "i0", name: "Ink", qty: 4}],
  n: computed(() => state.items.length),
});

function on_go() {
  state.at = "add";
}

function on_put() {
  state.items = [...state.items, {key: ("i" + String(state.seq)), name: state.draft, qty: 0}];
  state.seq = state.seq + 1;
  state.draft = "";
}

function on_back() {
  state.at = "list";
}
</script>

<template>
  <div>
    <div v-if="state.at === &quot;list&quot;">
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <span>Stock</span>
        <span>{{ String(state.n) }}</span>
        <div>
          <div v-for="item in state.items" :key="item.key">
            <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>{{ item.name }}</span>
              <span>{{ String(item.qty) }}</span>
            </div>
          </div>
        </div>
        <button type="button" @click="on_go">Add</button>
      </div>
    </div>
    <div v-if="state.at === &quot;add&quot;">
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <input v-model="state.draft" placeholder="Item" />
        <button type="button" @click="on_put">Save</button>
        <button type="button" @click="on_back">Stock</button>
      </div>
    </div>
  </div>
</template>
