<script>
  let unit = $state(350);
  let typed = $state("2");
  let opts = $state([{key: "gift", name: "Gift wrap", on: false}, {key: "note", name: "Receipt", on: true}]);
  let n = $derived((/^-?[0-9]+$/.test(typed) ? parseInt(typed, 10) : 0));
  let line = $derived((n * unit));
  let left = $derived((5000 - line));
  let due = $derived((line + 500));

  function on_gift() {
    opts = opts.map((r) => (r.key === "gift" ? {...r, on: !r.on} : r));
  }

  function on_note() {
    opts = opts.map((r) => (r.key === "note" ? {...r, on: !r.on} : r));
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-page)">
  <h1>Cart</h1>
  <div style="display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:var(--space-between-groups)">
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <small>Unit</small>
      <data>{String(unit)}</data>
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <small>Qty</small>
      <input bind:value={typed} placeholder="Qty" />
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <small>Line</small>
      <data>{String(line)}</data>
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <small>Due</small>
      <data>{String(due)}</data>
    </div>
  </div>
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small>To free ship</small>
    <data>{String(left)}</data>
  </div>
  <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <div>
      {#each opts as item (item.key)}
        <div>
          <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
            <span>{item.name}</span>
            <data>{String(item.on)}</data>
          </li>
        </div>
      {/each}
    </div>
    <button type="button" onclick={on_gift}>Gift</button>
    <button type="button" onclick={on_note}>Receipt</button>
  </div>
</div>
