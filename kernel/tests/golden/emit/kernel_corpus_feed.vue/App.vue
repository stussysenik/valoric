<script setup>
import { reactive } from "vue";

const state = reactive({
  at: "feed",
  posts: [{author: "System", body: "Welcome to Valoric", key: "p0"}, {author: "User", body: "First post", key: "p1"}],
});

function on_open() {
  state.at = "one";
}

function on_back() {
  state.at = "feed";
}
</script>

<template>
  <div>
    <div v-if="state.at === &quot;feed&quot;">
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <span>Feed</span>
        <div>
          <div v-for="item in state.posts" :key="item.key">
            <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
              <span>{{ item.author }}</span>
              <span>{{ item.body }}</span>
            </div>
          </div>
        </div>
        <button type="button" @click="on_open">Post</button>
      </div>
    </div>
    <div v-if="state.at === &quot;one&quot;">
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <span>Post</span>
        <button type="button" @click="on_back">Feed</button>
      </div>
    </div>
  </div>
</template>
