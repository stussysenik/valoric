<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-between-sections)">
  <h1 id="head">Split</h1>
  <div id="pick" class="g6" style="gap:var(--space-group-pad)">
  </div>
  <div id="tot" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small id="l1">Total</small>
    <data id="amt"></data>
  </div>
  <div id="hd" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small id="l2">Heads</small>
    <data id="hds"></data>
  </div>
  <div id="sh" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small id="l3">Share</small>
    <data id="shr"></data>
  </div>
  <div id="rem" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small id="l4">Odd</small>
    <data id="od"></data>
  </div>
  <ul id="who" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <li id="pnm"></li>
  </ul>
</div>
</main>
<?php get_footer(); ?>