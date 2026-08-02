<script>
  let count = $state(0);
  let t = $state(114);

  function on_inc() {
    count = count + 1;
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
  <data>{String(t)}</data>
  <button type="button" onclick={on_inc}>+1</button>
</div>
