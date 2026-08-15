import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() unit = 350;
  @property() typed = "2";
  @property() opts = [{key: "gift", name: "Gift wrap", on: false}, {key: "note", name: "Receipt", on: true}];

  get n() {    return (/^-?[0-9]+$/.test(this.typed) ? parseInt(this.typed, 10) : 0);  }

  get line() {    return (this.n * this.unit);  }

  get left() {    return (5000 - this.line);  }

  get due() {    return (this.line + 500);  }

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-page)">
      <h1>Cart</h1>
      <div style="display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:var(--space-between-groups)">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <small>Unit</small>
          <data>${String(this.unit)}</data>
        </div>
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <small>Qty</small>
          <input .value=${this.typed} placeholder="Qty" @input=${(e) => this.typed = e.target.value} />
        </div>
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <small>Line</small>
          <data>${String(this.line)}</data>
        </div>
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <small>Due</small>
          <data>${String(this.due)}</data>
        </div>
      </div>
      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
        <small>To free ship</small>
        <data>${String(this.left)}</data>
      </div>
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
        <div>
          ${this.opts.map((item) => html`}
            <div>
              <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                <span>${item.name}</span>
                <data>${String(item.on)}</data>
              </li>
            </div>
          `)}
        </div>
        <button type="button" @click=${this.on_gift}>Gift</button>
        <button type="button" @click=${this.on_note}>Receipt</button>
      </div>
    </div>
    `;
  }

  on_gift() {
    this.opts = this.opts.map((r) => (r.key === "gift" ? {...r, on: !r.on} : r));
  }

  on_note() {
    this.opts = this.opts.map((r) => (r.key === "note" ? {...r, on: !r.on} : r));
  }
}
