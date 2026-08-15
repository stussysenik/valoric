<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-page)">
  <h1 id="head">Cart</h1>
  <div id="sum" class="g4" style="gap:var(--space-between-groups)">
    <div id="c1" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <small id="l1">Unit</small>
      <data id="unitv"></data>
    </div>
    <div id="c2" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <small id="l2">Qty</small>
    </div>
    <div id="c3" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <small id="l3">Line</small>
      <data id="linev"></data>
    </div>
    <div id="c4" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <small id="l4">Due</small>
      <data id="duev"></data>
    </div>
  </div>
  <div id="free" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <small id="l5">To free ship</small>
    <data id="leftv"></data>
  </div>
  <div id="opt" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <ul id="rows" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <li id="orow" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
        <p id="onm"></p>
        <data id="onst"></data>
      </li>
    </ul>
  </div>
</div>
</main>
<?php get_footer(); ?>