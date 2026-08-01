<script setup>
import { reactive } from "vue";

const state = reactive({
  images: [{alt: "Mountains", key: "g0", url: "/img/mountains.png"}, {alt: "Ocean", key: "g1", url: "/img/ocean.png"}, {alt: "Forest", key: "g2", url: "/img/forest.png"}],
});
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <span>Gallery</span>
    <div>
      <div v-for="item in state.images" :key="item.key">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <span>{{ item.alt.toUpperCase() }}</span>
          <span>{{ item.url }}</span>
        </div>
      </div>
    </div>
  </div>
</template>
