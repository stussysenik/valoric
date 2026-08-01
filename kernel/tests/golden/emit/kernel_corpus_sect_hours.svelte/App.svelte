<script>
  let days = $state([{day: "Monday", key: "a", span: "11 – 19"}, {day: "Tuesday", key: "b", span: "11 – 19"}, {day: "Wednesday", key: "c", span: "11 – 19"}, {day: "Thursday", key: "d", span: "11 – 19"}, {day: "Friday", key: "e", span: "11 – 21"}, {day: "Saturday", key: "f", span: "10 – 21"}, {day: "Sunday", key: "g", span: "Closed"}]);
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
  <span style="color:var(--ink-100);font:var(--type-3)">Hours</span>
  <div>
    {#each days as item (item.key)}
      <div>
        <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups);padding:var(--space-within-group)">
          <span style="color:var(--ink-100);font:var(--type-1)">{item.day}</span>
          <span style="color:var(--ink-70);font:var(--type-mono0)">{item.span}</span>
        </div>
      </div>
    {/each}
  </div>
</div>
