<script setup>
import { reactive } from "vue";

const state = reactive({
  wait: [{key: "q0", name: "Alma"}, {key: "q1", name: "Bo"}],
  seat: [{key: "q2", name: "Cyd"}],
});

function on_call() {
  const moving = state.wait.find((r) => r.key === "q0");
  const kept = state.wait.filter((r) => r.key !== "q0");
  state.wait = kept;
  state.seat = moving === undefined ? state.seat : [...state.seat, moving];
}

function on_back() {
  const moving = state.seat.find((r) => r.key === "q0");
  const kept = state.seat.filter((r) => r.key !== "q0");
  state.seat = kept;
  state.wait = moving === undefined ? state.wait : [...state.wait, moving];
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
    <span>Queue</span>
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
      <button type="button" @click="on_call">Seat</button>
      <button type="button" @click="on_back">Recall</button>
    </div>
    <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>Waiting</span>
        <div>
          <div v-for="item in state.wait" :key="item.key">
            <span>{{ item.name }}</span>
          </div>
        </div>
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>Seated</span>
        <div>
          <div v-for="item in state.seat" :key="item.key">
            <span>{{ item.name }}</span>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>
