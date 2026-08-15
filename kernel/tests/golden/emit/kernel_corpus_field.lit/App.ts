import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() works = [{key: "a", note: "Colour study, three fields", txt: "Blue Red and Purple"}, {key: "b", note: "Editorial layout for a printed run", txt: "Long Format"}, {key: "c", note: "Identity and motion for a record label", txt: "Signal"}];

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
      <h1 style="color:var(--ink-100);font:var(--type-4)">Blue Red and Purple</h1>
      <p style="color:var(--ink-70);font:var(--type-1)">A field of colour, three at a time.</p>
      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-between-groups)">
        <div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--blue-70);padding:var(--space-between-sections);border-radius:var(--radius-m)">
          <h2 style="color:var(--paper-0);font:var(--type-3)">Blue</h2>
          <small style="color:var(--paper-0);font:var(--type-_1)">First field</small>
        </div>
        <div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--red-60);padding:var(--space-between-sections);border-radius:var(--radius-m)">
          <h2 style="color:var(--paper-0);font:var(--type-3)">Red</h2>
          <small style="color:var(--paper-0);font:var(--type-_1)">Second field</small>
        </div>
        <div style="display:flex;flex-direction:column;gap:var(--space-within-group);background-color:var(--blue-80);padding:var(--space-between-sections);border-radius:var(--radius-m)">
          <h2 style="color:var(--paper-0);font:var(--type-3)">Purple</h2>
          <small style="color:var(--paper-0);font:var(--type-_1)">Third field</small>
        </div>
      </div>
      <h2 style="color:var(--ink-100);font:var(--type-2)">Works</h2>
      <div>
        ${this.works.map((item) => html`}
          <div>
            <li style="display:flex;flex-direction:column;gap:var(--space-micro);background-color:var(--paper-20);padding:var(--space-group-pad);border-radius:var(--radius-m)">
              <span style="color:var(--ink-100);font:var(--type-2)">${item.txt}</span>
              <small style="color:var(--ink-70);font:var(--type-0)">${item.note}</small>
            </li>
          </div>
        `)}
      </div>
      <small style="color:var(--ink-50);font:var(--type-_1)">Built in Valoric</small>
    </div>
    `;
  }
}
