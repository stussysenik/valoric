<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="page" style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-10);max-width:var(--measure-text);padding:var(--space-page);margin-inline:auto">
  <div id="head" style="display:flex;flex-direction:column;gap:var(--space-within-group);align-items:center;text-align:center">
    <h1 id="title" style="color:var(--ink-100);font:var(--type-6);font-family:var(--type-serif);font-weight:var(--weight-light)">Studio Cargo</h1>
    <h2 id="tagline" style="color:var(--ink-70);font:var(--type-1);letter-spacing:var(--track-wide)">Design and direction</h2>
  </div>
  <p id="lede" style="color:var(--ink-50);max-width:var(--measure-narrow);align-items:center;text-align:center;font:var(--type-0);margin-inline:auto">Selected projects, organised as a grid of images with notes on process and material.</p>
  <div id="projects" class="g3" style="gap:var(--space-between-groups)">
    <figure id="a" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <img id="a-img" src="https://picsum.photos/400/300?img=1" alt="Field Notes" style="border:var(--stroke-thin) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-m)">
      <h2 id="a-title" style="color:var(--ink-100);font:var(--type-0);font-weight:var(--weight-med)">Field Notes</h2>
      <small id="a-note" style="color:var(--ink-50);font:var(--type-_1)">Material studies in colour and form</small>
    </figure>
    <figure id="b" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <img id="b-img" src="https://picsum.photos/400/300?img=2" alt="Signal System" style="border:var(--stroke-thin) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-m)">
      <h2 id="b-title" style="color:var(--ink-100);font:var(--type-0);font-weight:var(--weight-med)">Signal System</h2>
      <small id="b-note" style="color:var(--ink-50);font:var(--type-_1)">Identity and motion for a record label</small>
    </figure>
    <figure id="c" style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <img id="c-img" src="https://picsum.photos/400/300?img=3" alt="Long Format" style="border:var(--stroke-thin) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-m)">
      <h2 id="c-title" style="color:var(--ink-100);font:var(--type-0);font-weight:var(--weight-med)">Long Format</h2>
      <small id="c-note" style="color:var(--ink-50);font:var(--type-_1)">Editorial layout for a printed run</small>
    </figure>
  </div>
  <small id="foot" style="color:var(--ink-50);font:var(--type-_1)">Built with Valoric</small>
</div>
</main>
<?php get_footer(); ?>