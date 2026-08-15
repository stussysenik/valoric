import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() count = 0;
  @property() t = 114;

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <data>${String(this.t)}</data>
      <button type="button" @click=${this.on_inc}>+1</button>
    </div>
    `;
  }

  on_inc() {
    this.count = this.count + 1;
  }
}
