<script>
  let route = $state("shop");
  let cart = $state([]);
  let seq = $state(0);
  let products = $state([{img: "https://picsum.photos/seed/cap/400", key: "p1", name: "Broadway Cap", price: 3200}, {img: "https://picsum.photos/seed/shirt/400", key: "p2", name: "Linen Shirt", price: 6800}, {img: "https://picsum.photos/seed/belt/400", key: "p3", name: "Leather Belt", price: 4200}, {img: "https://picsum.photos/seed/tote/400", key: "p4", name: "Canvas Tote", price: 5500}]);
  let items = $derived(cart.length);

  function on_add(item) {
    cart = [...cart, {key: ("i" + String(seq)), name: item.name, price: item.price, qty: 1}];
    seq = seq + 1;
  }

  function on_cdrop(item) {
    cart = cart.filter((r) => r.key !== item.key);
  }

  function on_gos() {
    route = "shop";
  }

  function on_goc() {
    route = "cart";
  }
</script>

<div style="display:flex;flex-direction:column;gap:var(--space-page)">
  <h1>Division</h1>
  <div>
    {#if route === "shop"}
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <h2>New arrivals</h2>
        <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
          <div>
            {#each products as item (item.key)}
              <div>
                <li style="display:flex;flex-direction:column;gap:var(--space-micro)">
                  <figure>
                    <img src="https://picsum.photos/seed/commerce/400" alt="Product photo" />
                  </figure>
                  <span>{item.name}</span>
                  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                    <data>{String(item.price)}</data>
                    <button type="button" onclick={() => on_add(item)}>Add</button>
                  </div>
                </li>
              </div>
            {/each}
          </div>
        </div>
      </div>
    {/if}
    {#if route === "cart"}
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <h2>Your cart</h2>
        <div>
          {#each cart as item (item.key)}
            <div>
              <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                <span>{item.name}</span>
                <data>{String(item.qty)}</data>
                <button type="button" onclick={() => on_cdrop(item)}>Drop</button>
              </li>
            </div>
          {/each}
        </div>
        <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
          <small>Units</small>
          <data>{String(items)}</data>
        </div>
        <button type="button" onclick={() => checkout("checkout")}>Checkout</button>
      </div>
    {/if}
  </div>
  <nav style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
    <button type="button" onclick={on_gos}>Shop</button>
    <button type="button" onclick={on_goc}>Cart</button>
    <data>{String(items)}</data>
  </nav>
</div>
