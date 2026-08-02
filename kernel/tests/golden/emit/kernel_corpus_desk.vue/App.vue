<script setup>
import { reactive } from "vue";

const state = reactive({
  rows: [{at: "09:00", key: "d0", state: "open", who: "Alma"}, {at: "10:30", key: "d1", state: "hold", who: "Bo"}, {at: "13:15", key: "d2", state: "open", who: "Cyd"}],
});

function on_hold(item) {
  state.rows = state.rows.map((r) => (r.key === item.key ? {...r, state: "hold"} : r));
}

function on_done(item) {
  state.rows = state.rows.map((r) => (r.key === item.key ? {...r, state: "done"} : r));
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
    <h1>Desk</h1>
    <div>
      <div v-for="item in state.rows" :key="item.key">
        <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
          <span>{{ item.who }}</span>
          <data>{{ item.at }}</data>
          <small>{{ item.state.toUpperCase() }}</small>
          <button type="button" @click="on_hold(item)">Hold</button>
          <button type="button" @click="on_done(item)">Done</button>
        </li>
      </div>
    </div>
  </div>
</template>
