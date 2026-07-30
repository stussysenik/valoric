<script>
  let todos = $state([]);
  let draft = $state("");
  let seq = $state(0);

  function on_add() {
    todos = [...todos, {done: false, key: ("i" + String(seq)), txt: draft}];
    seq = seq + 1;
    draft = "";
  }

  function on_mark(item) {
    todos = todos.map((r) => (r.key === item.key ? {...r, done: !r.done} : r));
  }

  function on_del(item) {
    todos = todos.filter((r) => r.key !== item.key);
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
  <input bind:value={draft} placeholder="Task" />
  <button type="button" onclick={on_add}>Add</button>
  <div>
    {#each todos as item (item.key)}
      <div>
        <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
          <span>{item.txt}</span>
          <button type="button" onclick={() => on_mark(item)}>{String(item.done)}</button>
          <button type="button" onclick={() => on_del(item)}>Drop</button>
        </div>
      </div>
    {/each}
  </div>
</div>
