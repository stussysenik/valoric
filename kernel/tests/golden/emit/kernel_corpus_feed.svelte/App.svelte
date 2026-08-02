<script>
  let at = $state("feed");
  let posts = $state([{author: "System", body: "Welcome to Valoric", key: "p0"}, {author: "User", body: "First post", key: "p1"}]);

  function on_open() {
    at = "one";
  }

  function on_back() {
    at = "feed";
  }
</script>

<div>
  {#if at === "feed"}
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <h1>Feed</h1>
      <div>
        {#each posts as item (item.key)}
          <div>
            <li style="display:flex;flex-direction:column;gap:var(--space-micro)">
              <h2>{item.author}</h2>
              <p>{item.body}</p>
            </li>
          </div>
        {/each}
      </div>
      <button type="button" onclick={on_open}>Post</button>
    </div>
  {/if}
  {#if at === "one"}
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <h1>Post</h1>
      <button type="button" onclick={on_back}>Feed</button>
    </div>
  {/if}
</div>
