import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() wait = [{key: "q0", name: "Alma"}, {key: "q1", name: "Bo"}];
  @property() seat = [{key: "q2", name: "Cyd"}];

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
      <h1>Queue</h1>
      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
        <button type="button" @click=${this.on_call}>Seat</button>
        <button type="button" @click=${this.on_back}>Recall</button>
      </div>
      <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <h2>Waiting</h2>
          <div>
            ${this.wait.map((item) => html`}
              <div>
                <li>${item.name}</li>
              </div>
            `)}
          </div>
        </div>
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <h2>Seated</h2>
          <div>
            ${this.seat.map((item) => html`}
              <div>
                <li>${item.name}</li>
              </div>
            `)}
          </div>
        </div>
      </div>
    </div>
    `;
  }

  on_call() {
    const moving = this.wait.find((r) => r.key === "q0");
    const kept = this.wait.filter((r) => r.key !== "q0");
    this.wait = kept;
    this.seat = moving === undefined ? this.seat : [...this.seat, moving]
  }

  on_back() {
    const moving = this.seat.find((r) => r.key === "q0");
    const kept = this.seat.filter((r) => r.key !== "q0");
    this.seat = kept;
    this.wait = moving === undefined ? this.wait : [...this.wait, moving]
  }
}
