<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
  <h1 id="head">Board</h1>
  <div id="cols" class="g2" style="gap:var(--space-within-group)">
    <div id="olane" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <h2 id="ohd">Open</h2>
      <ul id="oeach" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <li id="olanec" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
          <p id="onm"></p>
        </li>
      </ul>
    </div>
    <div id="dlane" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <h2 id="dhd">Done</h2>
      <ul id="deach" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <li id="dlanec" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
          <p id="dnm"></p>
        </li>
      </ul>
    </div>
  </div>
</div>
</main>
<?php get_footer(); ?>