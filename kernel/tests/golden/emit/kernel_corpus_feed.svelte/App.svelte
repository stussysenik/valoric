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
      <span>Feed</span>
      <div>
        {#each posts as item (item.key)}
          <div>
            <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
              <span>{item.author}</span>
              <span>{item.body}</span>
            </div>
          </div>
        {/each}
      </div>
      <button type="button" onclick={on_open}>Post</button>
    </div>
  {/if}
  {#if at === "one"}
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <span>Post</span>
      <button type="button" onclick={on_back}>Feed</button>
    </div>
  {/if}
</div>
