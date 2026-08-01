<script>
  let images = $state([{alt: "Mountains", key: "g0", url: "/img/mountains.png"}, {alt: "Ocean", key: "g1", url: "/img/ocean.png"}, {alt: "Forest", key: "g2", url: "/img/forest.png"}]);
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
  <span>Gallery</span>
  <div>
    {#each images as item (item.key)}
      <div>
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <span>{item.alt.toUpperCase()}</span>
          <span>{item.url}</span>
        </div>
      </div>
    {/each}
  </div>
</div>
