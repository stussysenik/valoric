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
  <span>Cart</span>
  <div style="display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:var(--space-between-groups)">
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <span>Unit</span>
      <span>{String(unit)}</span>
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <span>Qty</span>
      <input bind:value={typed} placeholder="Qty" />
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <span>Line</span>
      <span>{String(line)}</span>
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <span>Due</span>
      <span>{String(due)}</span>
    </div>
  </div>
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <span>To free ship</span>
    <span>{String(left)}</span>
  </div>
  <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <div>
      {#each opts as item (item.key)}
        <div>
          <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
            <span>{item.name}</span>
            <span>{String(item.on)}</span>
          </div>
        </div>
      {/each}
    </div>
    <button type="button" onclick={on_gift}>Gift</button>
    <button type="button" onclick={on_note}>Receipt</button>
  </div>
</div>
