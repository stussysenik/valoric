import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() todos = [];
  @property() draft = "";
  @property() seq = 0;

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-groups)">
      <input .value=${this.draft} placeholder="Task" @input=${(e) => this.draft = e.target.value} />
      <button type="button" @click=${this.on_add}>Add</button>
      <div>
        ${this.todos.map((item) => html`}
          <div>
            <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-micro)">
              <span>${item.txt}</span>
              <button type="button" @click=${() => this.on_mark(item)}>${String(item.done)}</button>
              <button type="button" @click=${() => this.on_del(item)}>Drop</button>
            </li>
          </div>
        `)}
      </div>
    </div>
    `;
  }

  on_add() {
    this.todos = [...this.todos, {done: false, key: ("i" + String(this.seq)), txt: this.draft}];
    this.seq = this.seq + 1;
    this.draft = "";
  }

  on_mark(item) {
    this.todos = this.todos.map((r) => (r.key === item.key ? {...r, done: !r.done} : r));
  }

  on_del(item) {
    this.todos = this.todos.filter((r) => r.key !== "item.key");
  }
}
