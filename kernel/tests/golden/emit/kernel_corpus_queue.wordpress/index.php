<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
  <h1 id="head">Queue</h1>
  <div id="ctl" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
    <a id="back" href="feed.html">Recall</a>
  </div>
  <div id="lanes" class="g2" style="gap:var(--space-within-group)">
    <div id="wlane" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <h2 id="whd">Waiting</h2>
      <ul id="weach" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <li id="wnm"></li>
      </ul>
    </div>
    <div id="slane" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <h2 id="shd">Seated</h2>
      <ul id="seach" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <li id="snm"></li>
      </ul>
    </div>
  </div>
</div>
</main>
<?php get_footer(); ?>