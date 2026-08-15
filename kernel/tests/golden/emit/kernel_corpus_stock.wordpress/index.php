<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
  <div id="list" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <h1 id="head">Stock</h1>
    <data id="tally"></data>
    <ul id="rows" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <li id="row" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
        <p id="name"></p>
        <data id="qty"></data>
      </li>
    </ul>
    <a id="go" href="add.html">Add</a>
  </div>
</div>
</main>
<?php get_footer(); ?>