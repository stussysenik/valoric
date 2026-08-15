import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;


  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--paper-20);max-width:var(--measure-full);padding:var(--space-between-sections)">
      <small style="color:var(--ink-70);font:var(--type-mono0)">hello@studio</small>
      <small style="color:var(--ink-50);font:var(--type-mono0)">Made in Valoric</small>
    </div>
    `;
  }
}
