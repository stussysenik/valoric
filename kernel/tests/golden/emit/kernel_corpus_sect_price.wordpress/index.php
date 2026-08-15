<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="price" style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
  <h2 id="cost" style="color:var(--ink-100);font:var(--type-3)">Plans</h2>
  <ul id="tiers" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <li id="plan" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups);padding:var(--space-within-group)">
      <p id="tier" style="color:var(--ink-100);font:var(--type-1)"></p>
      <data id="rate" style="color:var(--ink-70);font:var(--type-mono0)"></data>
    </li>
  </ul>
</div>
</main>
<?php get_footer(); ?>