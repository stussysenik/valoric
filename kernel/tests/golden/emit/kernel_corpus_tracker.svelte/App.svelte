<script>
  let habits = $state([]);
  let draft = $state("");
  let seq = $state(0);

  function on_add() {
    habits = [...habits, {done: false, key: ("i" + String(seq)), txt: draft}];
    seq = seq + 1;
    draft = "";
  }

  function on_mark(item) {
    habits = habits.map((r) => (r.key === item.key ? {...r, done: !r.done} : r));
  }

  function on_del(item) {
    habits = habits.filter((r) => r.key !== item.key);
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-between-groups);background-color:var(--paper-20);padding:var(--space-between-sections)">
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group);background-color:var(--blue-70);padding:var(--space-group-pad);border-radius:var(--radius-m)">
    <span style="color:var(--paper-0);font:var(--type-3)">Habits</span>
    <span style="color:var(--blue-20);font:var(--type-1)">Today</span>
  </div>
  <input bind:value={draft} placeholder="Habit" style="background-color:var(--paper-0);color:var(--ink-100);padding:var(--space-within-group);border-radius:var(--radius-s)" />
  <button type="button" onclick={on_add} style="background-color:var(--green-60);color:var(--paper-0);transition-duration:var(--motion-fast);transition-timing-function:var(--motion-ease);padding:var(--space-within-group);border-radius:var(--radius-s);font:var(--type-1)">Add</button>
  <div>
    {#each habits as item (item.key)}
      <div>
        <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-inline);background-color:var(--paper-0);padding:var(--space-within-group);border-radius:var(--radius-s)">
          <span style="color:var(--ink-100);font:var(--type-0)">{item.txt}</span>
          <button type="button" onclick={() => on_mark(item)} style="background-color:var(--amber-20);color:var(--amber-70);padding:var(--space-inline);border-radius:var(--radius-full)">{String(item.done)}</button>
          <button type="button" onclick={() => on_del(item)} style="color:var(--red-60);padding:var(--space-inline);font:var(--type-_1)">Drop</button>
        </div>
      </div>
    {/each}
  </div>
</div>
