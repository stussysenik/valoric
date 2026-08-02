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
  <h1>Menu</h1>
  <nav style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
    <button type="button" onclick={on_gofile}>File</button>
    <button type="button" onclick={on_goedit}>Edit</button>
    <button type="button" onclick={on_goview}>View</button>
  </nav>
  <div>
    {#each items as item (item.key)}
      <div>
        <li>{item.label.toUpperCase()}</li>
      </div>
    {/each}
  </div>
  <div>
    {#if at === "file"}
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <h2>File</h2>
      </div>
    {/if}
    {#if at === "edit"}
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <h2>Edit</h2>
      </div>
    {/if}
    {#if at === "view"}
      <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <h2>View</h2>
      </div>
    {/if}
  </div>
</div>
