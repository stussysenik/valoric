import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() bill = "0";
  @property() rate = 15;

  get tip() {    return Math.trunc(((/^-?[0-9]+$/.test(this.bill) ? parseInt(this.bill, 10) : 0) * this.rate) / 100);  }

  get label() {    return (String(this.tip) + " (15%)");  }

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <span>${this.label}</span>
      <span>${String(this.tip)}</span>
      <input .value=${this.bill} placeholder="bill" @input=${(e) => this.bill = e.target.value} />
    </div>
    `;
  }
}
