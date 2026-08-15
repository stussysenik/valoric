import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() open = [{key: "b0", name: "Draft the specials board"}, {key: "b1", name: "Photograph the new arrivals"}];
  @property() done = [{key: "b2", name: "Renew the street permit"}];
  @property() draft = "";
  @property() seq = 0;

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
      <h1>Board</h1>
      <input .value=${this.draft} placeholder="Card" @input=${(e) => this.draft = e.target.value} />
      <button type="button" @click=${this.on_add}>Add</button>
      <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:var(--space-within-group)">
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <h2>Open</h2>
          <div>
            ${this.open.map((item) => html`}
              <div>
                <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                  <span>${item.name}</span>
                  <button type="button" @click=${() => this.on_odrop(item)}>Drop</button>
                </li>
              </div>
            `)}
          </div>
        </div>
        <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <h2>Done</h2>
          <div>
            ${this.done.map((item) => html`}
              <div>
                <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
                  <span>${item.name}</span>
                </li>
              </div>
            `)}
          </div>
        </div>
      </div>
    </div>
    `;
  }

  on_add() {
    this.open = [...this.open, {key: ("i" + String(this.seq)), name: this.draft}];
    this.seq = this.seq + 1;
    this.draft = "";
  }

  on_odrop(item) {
    this.open = this.open.filter((r) => r.key !== "item.key");
  }
}
