<script>
  let count = $state(0);

  function on_inc() {
    count = count + 1;
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--semantic-surface-desk);padding:var(--space-group-pad);border-radius:var(--radius-s)">
  <span style="color:var(--semantic-text-primary);font:var(--type-0)">{String(count)}</span>
  <button type="button" onclick={on_inc} style="background-color:var(--semantic-grammar-soft);transition-duration:var(--motion-fast);transition-timing-function:var(--motion-ease);font:var(--type-1)">+1</button>
</div>
