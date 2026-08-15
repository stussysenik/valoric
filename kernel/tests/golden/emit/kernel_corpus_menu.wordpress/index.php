<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-micro)">
  <h1 id="head">Menu</h1>
  <nav id="nav" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
    <a id="gofile" href="file.html">File</a>
    <a id="goedit" href="edit.html">Edit</a>
    <a id="goview" href="view.html">View</a>
  </nav>
  <ul id="list" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <li id="item"></li>
  </ul>
  <div id="body" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <div id="file" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <h2 id="filet">File</h2>
    </div>
  </div>
</div>
</main>
<?php get_footer(); ?>