<script>
  let at = $state("list");
  let draft = $state("");
  let seq = $state(1);
  let items = $state([{key: "i0", name: "Ink", qty: 4}]);
  let n = $derived(items.length);

  function on_go() {
    at = "add";
  }

  function on_put() {
    items = [...items, {key: ("i" + String(seq)), name: draft, qty: 0}];
    seq = seq + 1;
    draft = "";
  }

  function on_back() {
    at = "list";
  }
</script>

<div>
  {#if at === "list"}
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <h1>Stock</h1>
      <data>{String(n)}</data>
      <div>
        {#each items as item (item.key)}
          <div>
            <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>{item.name}</span>
              <data>{String(item.qty)}</data>
            </li>
          </div>
        {/each}
      </div>
      <button type="button" onclick={on_go}>Add</button>
    </div>
  {/if}
  {#if at === "add"}
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <input bind:value={draft} placeholder="Item" />
      <button type="button" onclick={on_put}>Save</button>
      <button type="button" onclick={on_back}>Stock</button>
    </div>
  {/if}
</div>
