import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() at = "list";
  @property() draft = "";
  @property() seq = 1;
  @property() items = [{key: "i0", name: "Ink", qty: 4}];

  get n() {    return this.items.length;  }

  render() {
    return html`
    <div>
      ${this.at === "add" ? html`
        <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <input .value=${this.draft} placeholder="Item" @input=${(e) => this.draft = e.target.value} />
          <button type="button" @click=${this.on_put}>Save</button>
          <button type="button" @click=${this.on_back}>Stock</button>
        </div>
    ` : ${this.at === "list" ? html`
        <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <h1>Stock</h1>
          <data>${String(this.n)}</data>
          <div>
            ${this.items.map((item) => html`}
              <div>
                <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                  <span>${item.name}</span>
                  <data>${String(item.qty)}</data>
                </li>
              </div>
            `)}
          </div>
          <button type="button" @click=${this.on_go}>Add</button>
        </div>
    ` : html``}}
    </div>

    `;
  }

  on_go() {
    this.at = "add";
  }

  on_put() {
    this.items = [...this.items, {key: ("i" + String(this.seq)), name: this.draft, qty: 0}];
    this.seq = this.seq + 1;
    this.draft = "";
  }

  on_back() {
    this.at = "list";
  }
}
