import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() proj = [{key: "a", note: "2024 — ongoing", txt: "Archive"}, {key: "b", note: "Commissions and collaborations", txt: "Studio"}, {key: "c", note: "Everything else", txt: "Index"}];

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-10);max-width:var(--measure-text);padding:var(--space-page);margin-inline:auto">
      <h1 style="color:var(--ink-100);font:var(--type-3)">Studio</h1>
      <p style="color:var(--ink-70);font:var(--type-1)">Design and software, made in one place.</p>
      <div>
        ${this.proj.map((item) => html`}
          <div>
            <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups);padding:var(--space-within-group)">
              <span style="color:var(--ink-100);font:var(--type-0)">${item.txt.toUpperCase()}</span>
              <small style="color:var(--ink-50);font:var(--type-mono0)">${item.note}</small>
            </li>
          </div>
        `)}
      </div>
      <small style="color:var(--ink-70);font:var(--type-mono0)">hello@studio</small>
    </div>
    `;
  }
}
