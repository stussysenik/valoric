<script setup>
import { computed, reactive } from "vue";

const state = reactive({
  route: "shop",
  cart: [],
  seq: 0,
  products: [{img: "https://picsum.photos/seed/cap/400", key: "p1", name: "Broadway Cap", price: 3200}, {img: "https://picsum.photos/seed/shirt/400", key: "p2", name: "Linen Shirt", price: 6800}, {img: "https://picsum.photos/seed/belt/400", key: "p3", name: "Leather Belt", price: 4200}, {img: "https://picsum.photos/seed/tote/400", key: "p4", name: "Canvas Tote", price: 5500}],
  items: computed(() => state.cart.length),
});

function on_add(item) {
  state.cart = [...state.cart, {key: ("i" + String(state.seq)), name: item.name, price: item.price, qty: 1}];
  state.seq = state.seq + 1;
}

function on_cdrop(item) {
  state.cart = state.cart.filter((r) => r.key !== item.key);
}

function on_gos() {
  state.route = "shop";
}

function on_goc() {
  state.route = "cart";
}
</script>

<template>
  <div style="display:flex;flex-direction:column;gap:var(--space-page)">
    <h1>Division</h1>
    <div>
      <div v-if="state.route === &quot;shop&quot;">
        <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <h2>New arrivals</h2>
          <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
            <div>
              <div v-for="item in state.products" :key="item.key">
                <li style="display:flex;flex-direction:column;gap:var(--space-micro)">
                  <figure>
                    <img src="https://picsum.photos/seed/commerce/400" alt="Product photo" />
                  </figure>
                  <span>{{ item.name }}</span>
                  <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                    <data>{{ String(item.price) }}</data>
                    <button type="button" @click="on_add(item)">Add</button>
                  </div>
                </li>
              </div>
            </div>
          </div>
        </div>
      </div>
      <div v-if="state.route === &quot;cart&quot;">
        <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <h2>Your cart</h2>
          <div>
            <div v-for="item in state.cart" :key="item.key">
              <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                <span>{{ item.name }}</span>
                <data>{{ String(item.qty) }}</data>
                <button type="button" @click="on_cdrop(item)">Drop</button>
              </li>
            </div>
          </div>
          <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
            <small>Units</small>
            <data>{{ String(state.items) }}</data>
          </div>
          <button type="button" @click="checkout("checkout")">Checkout</button>
        </div>
      </div>
    </div>
    <nav style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
      <button type="button" @click="on_gos">Shop</button>
      <button type="button" @click="on_goc">Cart</button>
      <data>{{ String(state.items) }}</data>
    </nav>
  </div>
</template>
