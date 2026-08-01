<script setup>
import { computed, reactive } from "vue";

const state = reactive({
  unit: 350,
  typed: "2",
  opts: [{key: "gift", name: "Gift wrap", on: false}, {key: "note", name: "Receipt", on: true}],
  n: computed(() => (/^-?[0-9]+$/.test(state.typed) ? parseInt(state.typed, 10) : 0)),
  line: computed(() => (state.n * state.unit)),
  left: computed(() => (5000 - state.line)),
  due: computed(() => (state.line + 500)),
});

function on_gift() {
  state.opts = state.opts.map((r) => (r.key === "gift" ? {...r, on: !r.on} : r));
}

function on_note() {
  state.opts = state.opts.map((r) => (r.key === "note" ? {...r, on: !r.on} : r));
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-page)">
    <span>Cart</span>
    <div style="display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:var(--space-between-groups)">
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>Unit</span>
        <span>{{ String(state.unit) }}</span>
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>Qty</span>
        <input v-model="state.typed" placeholder="Qty" />
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>Line</span>
        <span>{{ String(state.line) }}</span>
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>Due</span>
        <span>{{ String(state.due) }}</span>
      </div>
    </div>
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
      <span>To free ship</span>
      <span>{{ String(state.left) }}</span>
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <div>
        <div v-for="item in state.opts" :key="item.key">
          <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
            <span>{{ item.name }}</span>
            <span>{{ String(item.on) }}</span>
          </div>
        </div>
      </div>
      <button type="button" @click="on_gift">Gift</button>
      <button type="button" @click="on_note">Receipt</button>
    </div>
  </div>
</template>
