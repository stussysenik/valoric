<script setup>
import { reactive } from "vue";

const state = reactive({
  habits: [],
  draft: "",
  seq: 0,
});

function on_add() {
  state.habits = [...state.habits, {done: false, key: ("i" + String(state.seq)), txt: state.draft}];
  state.seq = state.seq + 1;
  state.draft = "";
}

function on_mark(item) {
  state.habits = state.habits.map((r) => (r.key === item.key ? {...r, done: !r.done} : r));
}

function on_del(item) {
  state.habits = state.habits.filter((r) => r.key !== item.key);
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-groups);background-color:var(--paper-20);padding:var(--space-between-sections)">
    <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group);background-color:var(--blue-70);padding:var(--space-group-pad);border-radius:var(--radius-m)">
      <span style="color:var(--paper-0);font:var(--type-3)">Habits</span>
      <span style="color:var(--blue-20);font:var(--type-1)">Today</span>
    </div>
    <input v-model="state.draft" placeholder="Habit" style="background-color:var(--paper-0);color:var(--ink-100);padding:var(--space-within-group);border-radius:var(--radius-s)" />
    <button type="button" @click="on_add" style="background-color:var(--green-60);color:var(--paper-0);transition-duration:var(--motion-fast);transition-timing-function:var(--motion-ease);padding:var(--space-within-group);border-radius:var(--radius-s);font:var(--type-1)">Add</button>
    <div>
      <div v-for="item in state.habits" :key="item.key">
        <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-inline);background-color:var(--paper-0);padding:var(--space-within-group);border-radius:var(--radius-s)">
          <span style="color:var(--ink-100);font:var(--type-0)">{{ item.txt }}</span>
          <button type="button" @click="on_mark(item)" style="background-color:var(--amber-20);color:var(--amber-70);padding:var(--space-inline);border-radius:var(--radius-full)">{{ String(item.done) }}</button>
          <button type="button" @click="on_del(item)" style="color:var(--red-60);padding:var(--space-inline);font:var(--type-_1)">Drop</button>
        </div>
      </div>
    </div>
  </div>
</template>
