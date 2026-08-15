import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() plans = [{key: "a", rate: "9", tier: "Solo"}, {key: "b", rate: "29", tier: "Studio"}, {key: "c", rate: "99", tier: "House"}];

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
      <h2 style="color:var(--ink-100);font:var(--type-3)">Plans</h2>
      <div>
        ${this.plans.map((item) => html`}
          <div>
            <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups);padding:var(--space-within-group)">
              <span style="color:var(--ink-100);font:var(--type-1)">${item.tier}</span>
              <data style="color:var(--ink-70);font:var(--type-mono0)">${item.rate}</data>
            </li>
          </div>
        `)}
      </div>
    </div>
    `;
  }
}
