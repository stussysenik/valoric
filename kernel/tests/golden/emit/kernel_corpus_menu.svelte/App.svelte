<script>
  let at = $state("file");
  let items = $state([{key: "f1", label: "File"}, {key: "e1", label: "Edit"}, {key: "v1", label: "View"}]);

  function on_gofile() {
    at = "file";
  }

  function on_goedit() {
    at = "edit";
  }

  function on_goview() {
    at = "view";
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-micro)">
  <span>Menu</span>
  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
    <button type="button" onclick={on_gofile}>File</button>
    <button type="button" onclick={on_goedit}>Edit</button>
    <button type="button" onclick={on_goview}>View</button>
  </div>
  <div>
    {#each items as item (item.key)}
      <div>
        <span>{item.label.toUpperCase()}</span>
      </div>
    {/each}
  </div>
  <div>
    {#if at === "file"}
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>File</span>
      </div>
    {/if}
    {#if at === "edit"}
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>Edit</span>
      </div>
    {/if}
    {#if at === "view"}
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <span>View</span>
      </div>
    {/if}
  </div>
</div>
