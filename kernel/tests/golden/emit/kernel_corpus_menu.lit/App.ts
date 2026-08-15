import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() at = "file";
  @property() items = [{key: "f1", label: "File"}, {key: "e1", label: "Edit"}, {key: "v1", label: "View"}];

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
      <h1>Menu</h1>
      <nav style="display:flex;flex-direction:row;flex-wrap:wrap;gap:var(--space-within-group)">
        <button type="button" @click=${this.on_gofile}>File</button>
        <button type="button" @click=${this.on_goedit}>Edit</button>
        <button type="button" @click=${this.on_goview}>View</button>
      </nav>
      <div>
        ${this.items.map((item) => html`}
          <div>
            <li>${item.label.toUpperCase()}</li>
          </div>
        `)}
      </div>
      <div>
        ${this.at === "view" ? html`
          <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
            <h2>View</h2>
          </div>
      ` : ${this.at === "edit" ? html`
          <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
            <h2>Edit</h2>
          </div>
      ` : ${this.at === "file" ? html`
          <div style="display:flex;flex-direction:column;gap:var(--space-micro)">
            <h2>File</h2>
          </div>
      ` : html``}}}
      </div>

    </div>
    `;
  }

  on_gofile() {
    this.at = "file";
  }

  on_goedit() {
    this.at = "edit";
  }

  on_goview() {
    this.at = "view";
  }
}
