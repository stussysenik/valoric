<script>
  let open = $state([{key: "b0", name: "Draft the specials board"}, {key: "b1", name: "Photograph the new arrivals"}]);
  let done = $state([{key: "b2", name: "Renew the street permit"}]);
  let draft = $state("");
  let seq = $state(0);

  function on_add() {
    open = [...open, {key: ("i" + String(seq)), name: draft}];
    seq = seq + 1;
    draft = "";
  }

  function on_odrop(item) {
    open = open.filter((r) => r.key !== item.key);
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
  <span>Board</span>
  <input bind:value={draft} placeholder="Card" />
  <button type="button" onclick={on_add}>Add</button>
  <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <span>Open</span>
      <div>
        {#each open as item (item.key)}
          <div>
            <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>{item.name}</span>
              <button type="button" onclick={() => on_odrop(item)}>Drop</button>
            </div>
          </div>
        {/each}
      </div>
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <span>Done</span>
      <div>
        {#each done as item (item.key)}
          <div>
            <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>{item.name}</span>
            </div>
          </div>
        {/each}
      </div>
    </div>
  </div>
</div>
