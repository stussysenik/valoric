"use client";

import { useState } from "react";

export default function App() {
  const [route, setRoute] = useState("shop");
  const [cart, setCart] = useState([]);
  const [seq, setSeq] = useState(0);
  const [products, setProducts] = useState([{img: "https://picsum.photos/seed/cap/400", key: "p1", name: "Broadway Cap", price: 3200}, {img: "https://picsum.photos/seed/shirt/400", key: "p2", name: "Linen Shirt", price: 6800}, {img: "https://picsum.photos/seed/belt/400", key: "p3", name: "Leather Belt", price: 4200}, {img: "https://picsum.photos/seed/tote/400", key: "p4", name: "Canvas Tote", price: 5500}]);
  const items = cart.length;

  function on_add(item) {
    setCart([...cart, {key: ("i" + String(seq)), name: item.name, price: item.price, qty: 1}]);
    setSeq(seq + 1);
  }

  function on_cdrop(item) {
    setCart(cart.filter((r) => r.key !== item.key));
  }

  function on_gos() {
    setRoute("shop");
  }

  function on_goc() {
    setRoute("cart");
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-page)"}}>
      <h1>Division</h1>
      <div>
        {route === "shop" && (
          <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
            <h2>New arrivals</h2>
            <div style={{display: "grid", gridTemplateColumns: "repeat(2,minmax(0,1fr))", gap: "var(--space-within-group)"}}>
              <div>
                {products.map((item) => (
                  <div key={item.key}>
                    <li style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
                      <figure>
                        <img src={"https://picsum.photos/seed/commerce/400"} alt={"Product photo"} />
                      </figure>
                      <span>{item.name}</span>
                      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
                        <data>{String(item.price)}</data>
                        <button type="button" onClick={() => on_add(item)}>Add</button>
                      </div>
                    </li>
                  </div>
                ))}
              </div>
            </div>
          </div>
        )}
        {route === "cart" && (
          <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
            <h2>Your cart</h2>
            <div>
              {cart.map((item) => (
                <div key={item.key}>
                  <li style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
                    <span>{item.name}</span>
                    <data>{String(item.qty)}</data>
                    <button type="button" onClick={() => on_cdrop(item)}>Drop</button>
                  </li>
                </div>
              ))}
            </div>
            <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
              <small>Units</small>
              <data>{String(items)}</data>
            </div>
            <button type="button" onClick={() => checkout("checkout")}>Checkout</button>
          </div>
        )}
      </div>
      <nav style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
        <button type="button" onClick={on_gos}>Shop</button>
        <button type="button" onClick={on_goc}>Cart</button>
        <data>{String(items)}</data>
      </nav>
    </div>
  );
}
