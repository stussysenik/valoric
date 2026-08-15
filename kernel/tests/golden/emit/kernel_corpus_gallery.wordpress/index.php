<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
  <h1 id="head">Gallery</h1>
  <ul id="list" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <li id="img" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <p id="cap"></p>
      <small id="src"></small>
    </li>
  </ul>
</div>
</main>
<?php get_footer(); ?>