<script>
  let s = $state("hi");
  let n = $state(7);
  let b = $state(true);

  function on_put() {
    s = "x";
  }

  function on_tog() {
    b = !b;
  }

  function on_inc() {
    n = n + 1;
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-between-sections)">
  <span>{s}</span>
  <span>{String(n)}</span>
  <button type="button" onclick={on_put}>{s.toUpperCase()}</button>
  <button type="button" onclick={on_tog}>T</button>
  <button type="button" onclick={on_inc}>+</button>
  <span>{String(b)}</span>
  <input bind:value={s} placeholder="type" />
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <span>deep</span>
  </div>
</div>
