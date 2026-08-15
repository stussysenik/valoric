import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() amount = 12000;
  @property() heads = 5;
  @property() party = [{key: "p0", name: "Alma"}, {key: "p1", name: "Bo"}, {key: "p2", name: "Cyd"}];

  get share() {    return (this.heads === 0 ? 0 : Math.trunc(this.amount / this.heads));  }

  get odd() {    return (this.heads === 0 ? 0 : this.amount % this.heads);  }

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections)">
      <h1>Split</h1>
      <div style="display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:var(--space-group-pad)">
        <button type="button" @click=${this.on_p1}>10</button>
        <button type="button" @click=${this.on_p2}>20</button>
        <button type="button" @click=${this.on_p3}>50</button>
        <button type="button" @click=${this.on_p4}>100</button>
        <button type="button" @click=${this.on_p5}>200</button>
        <button type="button" @click=${this.on_p6}>500</button>
      </div>
      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
        <small>Total</small>
        <data>${String(this.amount)}</data>
      </div>
      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
        <small>Heads</small>
        <data>${String(this.heads)}</data>
        <button type="button" @click=${this.on_more}>Add</button>
        <button type="button" @click=${this.on_few}>Reset</button>
      </div>
      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
        <small>Share</small>
        <data>${String(this.share)}</data>
      </div>
      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
        <small>Odd</small>
        <data>${String(this.odd)}</data>
      </div>
      <div>
        ${this.party.map((item) => html`}
          <div>
            <li>${item.name}</li>
          </div>
        `)}
      </div>
    </div>
    `;
  }

  on_p1() {
    this.amount = 1000;
  }

  on_p2() {
    this.amount = 2000;
  }

  on_p3() {
    this.amount = 5000;
  }

  on_p4() {
    this.amount = 10000;
  }

  on_p5() {
    this.amount = 20000;
  }

  on_p6() {
    this.amount = 50000;
  }

  on_more() {
    this.heads = this.heads + 1;
  }

  on_few() {
    this.heads = 2;
  }
}
