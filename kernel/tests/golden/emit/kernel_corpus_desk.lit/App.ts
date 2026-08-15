import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() rows = [{at: "09:00", key: "d0", state: "open", who: "Alma"}, {at: "10:30", key: "d1", state: "hold", who: "Bo"}, {at: "13:15", key: "d2", state: "open", who: "Cyd"}];

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
      <h1>Desk</h1>
      <div>
        ${this.rows.map((item) => html`}
          <div>
            <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>${item.who}</span>
              <data>${item.at}</data>
              <small>${item.state.toUpperCase()}</small>
              <button type="button" @click=${() => this.on_hold(item)}>Hold</button>
              <button type="button" @click=${() => this.on_done(item)}>Done</button>
            </li>
          </div>
        `)}
      </div>
    </div>
    `;
  }

  on_hold(item) {
    this.rows = this.rows.map((r) => (r.key === item.key ? {...r, state: "hold"} : r));
  }

  on_done(item) {
    this.rows = this.rows.map((r) => (r.key === item.key ? {...r, state: "done"} : r));
  }
}
