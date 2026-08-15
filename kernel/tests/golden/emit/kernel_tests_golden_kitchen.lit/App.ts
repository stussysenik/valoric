import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() s = "hi";
  @property() n = 7;
  @property() b = true;

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections)">
      <span>${this.s}</span>
      <span>${String(this.n)}</span>
      <button type="button" @click=${this.on_put}>${this.s.toUpperCase()}</button>
      <button type="button" @click=${this.on_tog}>T</button>
      <button type="button" @click=${this.on_inc}>+</button>
      <span>${String(this.b)}</span>
      <input .value=${this.s} placeholder="type" @input=${(e) => this.s = e.target.value} />
      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
        <span>deep</span>
      </div>
    </div>
    `;
  }

  on_put() {
    this.s = "x";
  }

  on_tog() {
    this.b = !this.b;
  }

  on_inc() {
    this.n = this.n + 1;
  }
}
