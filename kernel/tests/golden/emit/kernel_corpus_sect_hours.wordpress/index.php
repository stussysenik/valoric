<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="hours" style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
  <h2 id="open" style="color:var(--ink-100);font:var(--type-3)">Hours</h2>
  <ul id="week" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <li id="line" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups);padding:var(--space-within-group)">
      <p id="day" style="color:var(--ink-100);font:var(--type-1)"></p>
      <data id="span" style="color:var(--ink-70);font:var(--type-mono0)"></data>
    </li>
  </ul>
</div>
</main>
<?php get_footer(); ?>