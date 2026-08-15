import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() route = "shop";
  @property() cart = [];
  @property() seq = 0;
  @property() products = [{img: "https://picsum.photos/seed/cap/400", key: "p1", name: "Broadway Cap", price: 3200}, {img: "https://picsum.photos/seed/shirt/400", key: "p2", name: "Linen Shirt", price: 6800}, {img: "https://picsum.photos/seed/belt/400", key: "p3", name: "Leather Belt", price: 4200}, {img: "https://picsum.photos/seed/tote/400", key: "p4", name: "Canvas Tote", price: 5500}];

  get items() {    return this.cart.length;  }

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-page)">
      <h1>Division</h1>
      <div>
        ${this.route === "cart" ? html`
          <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
            <h2>Your cart</h2>
            <div>
              ${this.cart.map((item) => html`}
                <div>
                  <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                    <span>${item.name}</span>
                    <data>${String(item.qty)}</data>
                    <button type="button" @click=${() => this.on_cdrop(item)}>Drop</button>
                  </li>
                </div>
              `)}
            </div>
            <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <small>Units</small>
              <data>${String(this.items)}</data>
            </div>
            <button type="button" @click=${() => checkout('checkout')}>Checkout</button>
          </div>
      ` : ${this.route === "shop" ? html`
          <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
            <h2>New arrivals</h2>
            <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
              <div>
                ${this.products.map((item) => html`}
                  <div>
                    <li style="display:flex;flex-direction:column;gap:var(--space-micro)">
                      <figure>
                        <img src="https://picsum.photos/seed/commerce/400" alt="Product photo" />
                      </figure>
                      <span>${item.name}</span>
                      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                        <data>${String(item.price)}</data>
                        <button type="button" @click=${() => this.on_add(item)}>Add</button>
                      </div>
                    </li>
                  </div>
                `)}
              </div>
            </div>
          </div>
      ` : html``}}
      </div>

      <nav style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
        <button type="button" @click=${this.on_gos}>Shop</button>
        <button type="button" @click=${this.on_goc}>Cart</button>
        <data>${String(this.items)}</data>
      </nav>
    </div>
    `;
  }

  on_add(item) {
    this.cart = [...this.cart, {key: ("i" + String(this.seq)), name: item.name, price: item.price, qty: 1}];
    this.seq = this.seq + 1;
  }

  on_cdrop(item) {
    this.cart = this.cart.filter((r) => r.key !== "item.key");
  }

  on_gos() {
    this.route = "shop";
  }

  on_goc() {
    this.route = "cart";
  }
}
