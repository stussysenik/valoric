<script>
  let wait = $state([{key: "q0", name: "Alma"}, {key: "q1", name: "Bo"}]);
  let seat = $state([{key: "q2", name: "Cyd"}]);

  function on_call() {
    const moving = wait.find((r) => r.key === "q0");
    const kept = wait.filter((r) => r.key !== "q0");
    wait = kept;
    seat = moving === undefined ? seat : [...seat, moving];
  }

  function on_back() {
    const moving = seat.find((r) => r.key === "q0");
    const kept = seat.filter((r) => r.key !== "q0");
    seat = kept;
    wait = moving === undefined ? wait : [...wait, moving];
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
  <span>Queue</span>
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
    <button type="button" onclick={on_call}>Seat</button>
    <button type="button" onclick={on_back}>Recall</button>
  </div>
  <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <span>Waiting</span>
      <div>
        {#each wait as item (item.key)}
          <div>
            <span>{item.name}</span>
          </div>
        {/each}
      </div>
    </div>
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <span>Seated</span>
      <div>
        {#each seat as item (item.key)}
          <div>
            <span>{item.name}</span>
          </div>
        {/each}
      </div>
    </div>
  </div>
</div>
