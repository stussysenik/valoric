import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() parts = [{key: "a", name: "Draw", note: "Shapes, text and frames on one canvas"}, {key: "b", name: "Bind", note: "Values follow the data they came from"}, {key: "c", name: "Ship", note: "One document, every target"}];

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-10);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
      <h2 style="color:var(--ink-100);font:var(--type-3)">What it does</h2>
      <div>
        ${this.parts.map((item) => html`}
          <div>
            <li style="display:flex;flex-direction:column;gap:var(--space-within-group);padding:var(--space-within-group)">
              <span style="color:var(--ink-100);font:var(--type-1)">${item.name}</span>
              <small style="color:var(--ink-70);font:var(--type-0)">${item.note}</small>
            </li>
          </div>
        `)}
      </div>
    </div>
    `;
  }
}
