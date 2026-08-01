<script>
  let rows = $state([{at: "09:00", key: "d0", state: "open", who: "Alma"}, {at: "10:30", key: "d1", state: "hold", who: "Bo"}, {at: "13:15", key: "d2", state: "open", who: "Cyd"}]);

  function on_hold(item) {
    rows = rows.map((r) => (r.key === item.key ? {...r, state: "hold"} : r));
  }

  function on_done(item) {
    rows = rows.map((r) => (r.key === item.key ? {...r, state: "done"} : r));
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
  <span>Desk</span>
  <div>
    {#each rows as item (item.key)}
      <div>
        <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
          <span>{item.who}</span>
          <span>{item.at}</span>
          <span>{item.state.toUpperCase()}</span>
          <button type="button" onclick={() => on_hold(item)}>Hold</button>
          <button type="button" onclick={() => on_done(item)}>Done</button>
        </div>
      </div>
    {/each}
  </div>
</div>
