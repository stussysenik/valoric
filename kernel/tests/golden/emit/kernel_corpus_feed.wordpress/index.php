<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
  <div id="feed" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <h1 id="head">Feed</h1>
    <ul id="list" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <li id="post" style="display:flex;flex-direction:column;gap:var(--space-micro)">
        <h2 id="author"></h2>
        <p id="body"></p>
      </li>
    </ul>
    <a id="open" href="one.html">Post</a>
  </div>
</div>
</main>
<?php get_footer(); ?>