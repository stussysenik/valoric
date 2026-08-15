<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
  <h1 id="head">Desk</h1>
  <ul id="list" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <li id="row" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
      <p id="who"></p>
      <data id="at"></data>
      <small id="st"></small>
    </li>
  </ul>
</div>
</main>
<?php get_footer(); ?>