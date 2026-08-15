<?php get_header(); ?>
<main id="primary" class="site-main">
<div id="app" style="display:flex;flex-direction:column;gap:var(--space-page)">
  <h1 id="head">Division</h1>
  <div id="route" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
    <div id="shop" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <h2 id="sh">New arrivals</h2>
      <div id="grid" class="g2" style="gap:var(--space-within-group)">
        <ul id="rows" style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <li id="card" style="display:flex;flex-direction:column;gap:var(--space-micro)">
            <figure>
              <img id="pimg" src="https://picsum.photos/seed/commerce/400" alt="Product photo">
            </figure>
            <p id="pname"></p>
            <div id="row" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <data id="pprice"></data>
            </div>
          </li>
        </ul>
      </div>
    </div>
  </div>
  <nav id="nav" style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <a id="gos" href="shop.html">Shop</a>
    <a id="goc" href="cart.html">Cart</a>
    <data id="ccount"></data>
  </nav>
</div>
</main>
<?php get_footer(); ?>