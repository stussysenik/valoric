import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;


  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-text);padding:var(--space-page);margin-inline:auto">
      <h1 style="color:var(--ink-100);font:var(--type-5)">Studio</h1>
      <p style="color:var(--ink-70);font:var(--type-1)">Design and software, made in one place.</p>
      <small style="color:var(--ink-50);font:var(--type-mono0)">Open Monday to Friday</small>
    </div>
    `;
  }
}
