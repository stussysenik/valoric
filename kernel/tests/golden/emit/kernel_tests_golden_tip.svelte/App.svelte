<script>
  let bill = $state("0");
  let rate = $state(15);
  let tip = $derived(Math.trunc(((/^-?[0-9]+$/.test(bill) ? parseInt(bill, 10) : 0) * rate) / 100));
  let label = $derived((String(tip) + " (15%)"));
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
  <span>{label}</span>
  <span>{String(tip)}</span>
  <input bind:value={bill} placeholder="bill" />
</div>
