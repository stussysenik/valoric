<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-between-groups);background-color:var(--paper-20);padding:var(--space-between-sections)">
  <div id="head" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group);background-color:var(--blue-70);padding:var(--space-group-pad);border-radius:var(--radius-m)">
    <h1 id="title" style="color:var(--paper-0);font:var(--type-3)">Habits</h1>
    <small id="tally" style="color:var(--blue-20);font:var(--type-1)">Today</small>
  </div>
  <ul id="list" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <li id="row" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-inline);background-color:var(--paper-0);padding:var(--space-within-group);border-radius:var(--radius-s)">
      <p id="name" style="color:var(--ink-100);font:var(--type-0)"></p>
    </li>
  </ul>
</div>
</main>
<?php get_footer(); ?>