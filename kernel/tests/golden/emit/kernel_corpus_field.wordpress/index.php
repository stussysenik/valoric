<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="site" style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
  <h1 id="wordmark" style="color:var(--ink-100);font:var(--type-4)">Blue Red and Purple</h1>
  <p id="line" style="color:var(--ink-70);font:var(--type-1)">A field of colour, three at a time.</p>
  <div id="fields" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups)">
    <div id="blue" style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--blue-70);padding:var(--space-between-sections);border-radius:var(--radius-m)">
      <h2 id="blue-head" style="color:var(--paper-0);font:var(--type-3)">Blue</h2>
      <small id="blue-note" style="color:var(--paper-0);font:var(--type-_1)">First field</small>
    </div>
    <div id="red" style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--red-60);padding:var(--space-between-sections);border-radius:var(--radius-m)">
      <h2 id="red-head" style="color:var(--paper-0);font:var(--type-3)">Red</h2>
      <small id="red-note" style="color:var(--paper-0);font:var(--type-_1)">Second field</small>
    </div>
    <div id="violet" style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--blue-80);padding:var(--space-between-sections);border-radius:var(--radius-m)">
      <h2 id="violet-head" style="color:var(--paper-0);font:var(--type-3)">Purple</h2>
      <small id="violet-note" style="color:var(--paper-0);font:var(--type-_1)">Third field</small>
    </div>
  </div>
  <h2 id="works" style="color:var(--ink-100);font:var(--type-2)">Works</h2>
  <ul id="list" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <li id="item" style="display:flex;flex-direction:column;gap:var(--space-micro);background-color:var(--paper-20);padding:var(--space-group-pad);border-radius:var(--radius-m)">
      <p id="name" style="color:var(--ink-100);font:var(--type-2)"></p>
      <small id="note" style="color:var(--ink-70);font:var(--type-0)"></small>
    </li>
  </ul>
  <small id="foot" style="color:var(--ink-50);font:var(--type-_1)">Built in Valoric</small>
</div>
</main>
<?php get_footer(); ?>