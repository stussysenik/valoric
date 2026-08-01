<script setup>
import { reactive } from "vue";

const state = reactive({
  open: [{key: "b0", name: "Draft the specials board"}, {key: "b1", name: "Photograph the new arrivals"}],
  done: [{key: "b2", name: "Renew the street permit"}],
  draft: "",
  seq: 0,
});

function on_add() {
  state.open = [...state.open, {key: ("i" + String(state.seq)), name: state.draft}];
  state.seq = state.seq + 1;
  state.draft = "";
}

function on_odrop(item) {
  state.open = state.open.filter((r) => r.key !== item.key);
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
    <span>Board</span>
    <input v-model="state.draft" placeholder="Card" />
    <button type="button" @click="on_add">Add</button>
    <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>Open</span>
        <div>
          <div v-for="item in state.open" :key="item.key">
            <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>{{ item.name }}</span>
              <button type="button" @click="on_odrop(item)">Drop</button>
            </div>
          </div>
        </div>
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>Done</span>
        <div>
          <div v-for="item in state.done" :key="item.key">
            <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>{{ item.name }}</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>
