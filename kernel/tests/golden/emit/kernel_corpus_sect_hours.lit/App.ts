import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() days = [{day: "Monday", key: "a", span: "11 – 19"}, {day: "Tuesday", key: "b", span: "11 – 19"}, {day: "Wednesday", key: "c", span: "11 – 19"}, {day: "Thursday", key: "d", span: "11 – 19"}, {day: "Friday", key: "e", span: "11 – 21"}, {day: "Saturday", key: "f", span: "10 – 21"}, {day: "Sunday", key: "g", span: "Closed"}];

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
      <h2 style="color:var(--ink-100);font:var(--type-3)">Hours</h2>
      <div>
        ${this.days.map((item) => html`}
          <div>
            <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups);padding:var(--space-within-group)">
              <span style="color:var(--ink-100);font:var(--type-1)">${item.day}</span>
              <data style="color:var(--ink-70);font:var(--type-mono0)">${item.span}</data>
            </li>
          </div>
        `)}
      </div>
    </div>
    `;
  }
}
