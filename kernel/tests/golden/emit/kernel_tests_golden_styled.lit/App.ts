import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() count = 0;

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--semantic-surface-desk);padding:var(--space-group-pad);border-radius:var(--radius-s)">
      <span style="color:var(--semantic-text-primary);font:var(--type-0)">${String(this.count)}</span>
      <button type="button" @click=${this.on_inc} style="background-color:var(--semantic-grammar-soft);transition-duration:var(--motion-fast);transition-timing-function:var(--motion-ease);font:var(--type-1)">+1</button>
    </div>
    `;
  }

  on_inc() {
    this.count = this.count + 1;
  }
}
