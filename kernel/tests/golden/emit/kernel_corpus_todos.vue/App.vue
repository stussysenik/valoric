<script setup>
import { reactive } from "vue";

const state = reactive({
  todos: [],
  draft: "",
  seq: 0,
});

function on_add() {
  state.todos = [...state.todos, {done: false, key: ("i" + String(state.seq)), txt: state.draft}];
  state.seq = state.seq + 1;
  state.draft = "";
}

function on_mark(item) {
  state.todos = state.todos.map((r) => (r.key === item.key ? {...r, done: !r.done} : r));
}

function on_del(item) {
  state.todos = state.todos.filter((r) => r.key !== item.key);
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
    <input v-model="state.draft" placeholder="Task" />
    <button type="button" @click="on_add">Add</button>
    <div>
      <div v-for="item in state.todos" :key="item.key">
        <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
          <span>{{ item.txt }}</span>
          <button type="button" @click="on_mark(item)">{{ String(item.done) }}</button>
          <button type="button" @click="on_del(item)">Drop</button>
        </div>
      </div>
    </div>
  </div>
</template>
