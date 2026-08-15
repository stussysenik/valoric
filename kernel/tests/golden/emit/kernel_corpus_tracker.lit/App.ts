import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() habits = [];
  @property() draft = "";
  @property() seq = 0;

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-groups);background-color:var(--paper-20);padding:var(--space-between-sections)">
      <div style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group);background-color:var(--blue-70);padding:var(--space-group-pad);border-radius:var(--radius-m)">
        <h1 style="color:var(--paper-0);font:var(--type-3)">Habits</h1>
        <small style="color:var(--blue-20);font:var(--type-1)">Today</small>
      </div>
      <input .value=${this.draft} placeholder="Habit" @input=${(e) => this.draft = e.target.value} style="background-color:var(--paper-0);color:var(--ink-100);padding:var(--space-within-group);border-radius:var(--radius-s)" />
      <button type="button" @click=${this.on_add} style="background-color:var(--green-60);color:var(--paper-0);transition-duration:var(--motion-fast);transition-timing-function:var(--motion-ease);padding:var(--space-within-group);border-radius:var(--radius-s);font:var(--type-1)">Add</button>
      <div>
        ${this.habits.map((item) => html`}
          <div>
            <li style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-inline);background-color:var(--paper-0);padding:var(--space-within-group);border-radius:var(--radius-s)">
              <span style="color:var(--ink-100);font:var(--type-0)">${item.txt}</span>
              <button type="button" @click=${() => this.on_mark(item)} style="background-color:var(--amber-20);color:var(--amber-70);padding:var(--space-inline);border-radius:var(--radius-full)">${String(item.done)}</button>
              <button type="button" @click=${() => this.on_del(item)} style="color:var(--red-60);padding:var(--space-inline);font:var(--type-_1)">Drop</button>
            </li>
          </div>
        `)}
      </div>
    </div>
    `;
  }

  on_add() {
    this.habits = [...this.habits, {done: false, key: ("i" + String(this.seq)), txt: this.draft}];
    this.seq = this.seq + 1;
    this.draft = "";
  }

  on_mark(item) {
    this.habits = this.habits.map((r) => (r.key === item.key ? {...r, done: !r.done} : r));
  }

  on_del(item) {
    this.habits = this.habits.filter((r) => r.key !== "item.key");
  }
}
