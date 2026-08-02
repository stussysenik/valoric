<script>
  let amount = $state(12000);
  let heads = $state(5);
  let party = $state([{key: "p0", name: "Alma"}, {key: "p1", name: "Bo"}, {key: "p2", name: "Cyd"}]);
  let share = $derived((heads === 0 ? 0 : Math.trunc(amount / heads)));
  let odd = $derived((heads === 0 ? 0 : amount % heads));

  function on_p1() {
    amount = 1000;
  }

  function on_p2() {
    amount = 2000;
  }

  function on_p3() {
    amount = 5000;
  }

  function on_p4() {
    amount = 10000;
  }

  function on_p5() {
    amount = 20000;
  }

  function on_p6() {
    amount = 50000;
  }

  function on_more() {
    heads = heads + 1;
  }

  function on_few() {
    heads = 2;
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-between-sections)">
  <h1>Split</h1>
  <div style="display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:var(--space-group-pad)">
    <button type="button" onclick={on_p1}>10</button>
    <button type="button" onclick={on_p2}>20</button>
    <button type="button" onclick={on_p3}>50</button>
    <button type="button" onclick={on_p4}>100</button>
    <button type="button" onclick={on_p5}>200</button>
    <button type="button" onclick={on_p6}>500</button>
  </div>
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small>Total</small>
    <data>{String(amount)}</data>
  </div>
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small>Heads</small>
    <data>{String(heads)}</data>
    <button type="button" onclick={on_more}>Add</button>
    <button type="button" onclick={on_few}>Reset</button>
  </div>
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small>Share</small>
    <data>{String(share)}</data>
  </div>
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small>Odd</small>
    <data>{String(odd)}</data>
  </div>
  <div>
    {#each party as item (item.key)}
      <div>
        <li>{item.name}</li>
      </div>
    {/each}
  </div>
</div>
