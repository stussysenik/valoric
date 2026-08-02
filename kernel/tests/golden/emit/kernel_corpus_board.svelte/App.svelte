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
  <h1>Board</h1>
  <input bind:value={draft} placeholder="Card" />
  <button type="button" onclick={on_add}>Add</button>
  <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <h2>Open</h2>
      <div>
        {#each open as item (item.key)}
          <div>
            <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>{item.name}</span>
              <button type="button" onclick={() => on_odrop(item)}>Drop</button>
            </li>
          </div>
        {/each}
      </div>
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <h2>Done</h2>
      <div>
        {#each done as item (item.key)}
          <div>
            <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>{item.name}</span>
            </li>
          </div>
        {/each}
      </div>
    </div>
  </div>
</div>
