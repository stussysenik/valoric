<script setup>
import { computed, reactive } from "vue";

const state = reactive({
  amount: 12000,
  heads: 5,
  party: [{key: "p0", name: "Alma"}, {key: "p1", name: "Bo"}, {key: "p2", name: "Cyd"}],
  share: computed(() => (state.heads === 0 ? 0 : Math.trunc(state.amount / state.heads))),
  odd: computed(() => (state.heads === 0 ? 0 : state.amount % state.heads)),
});

function on_p1() {
  state.amount = 1000;
}

function on_p2() {
  state.amount = 2000;
}

function on_p3() {
  state.amount = 5000;
}

function on_p4() {
  state.amount = 10000;
}

function on_p5() {
  state.amount = 20000;
}

function on_p6() {
  state.amount = 50000;
}

function on_more() {
  state.heads = state.heads + 1;
}

function on_few() {
  state.heads = 2;
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-sections)">
    <h1>Split</h1>
    <div style="display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:var(--space-group-pad)">
      <button type="button" @click="on_p1">10</button>
      <button type="button" @click="on_p2">20</button>
      <button type="button" @click="on_p3">50</button>
      <button type="button" @click="on_p4">100</button>
      <button type="button" @click="on_p5">200</button>
      <button type="button" @click="on_p6">500</button>
    </div>
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
      <small>Total</small>
      <data>{{ String(state.amount) }}</data>
    </div>
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
      <small>Heads</small>
      <data>{{ String(state.heads) }}</data>
      <button type="button" @click="on_more">Add</button>
      <button type="button" @click="on_few">Reset</button>
    </div>
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
      <small>Share</small>
      <data>{{ String(state.share) }}</data>
    </div>
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
      <small>Odd</small>
      <data>{{ String(state.odd) }}</data>
    </div>
    <div>
      <div v-for="item in state.party" :key="item.key">
        <li>{{ item.name }}</li>
      </div>
    </div>
  </div>
</template>
