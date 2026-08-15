<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="feat" style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-10);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
  <h2 id="what" style="color:var(--ink-100);font:var(--type-3)">What it does</h2>
  <ul id="grid" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <li id="card" style="display:flex;flex-direction:column;gap:var(--space-within-group);padding:var(--space-within-group)">
      <p id="name" style="color:var(--ink-100);font:var(--type-1)"></p>
      <small id="note" style="color:var(--ink-70);font:var(--type-0)"></small>
    </li>
  </ul>
</div>
</main>
<?php get_footer(); ?>