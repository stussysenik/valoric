<script>
  let count = $state(0);

  function on_inc() {
    count = count + 1;
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
  <span>{String(count)}</span>
  <button type="button" onclick={on_inc}>+1</button>
</div>
