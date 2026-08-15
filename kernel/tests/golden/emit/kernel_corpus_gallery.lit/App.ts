import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() images = [{alt: "Mountains", key: "g0", url: "/img/mountains.png"}, {alt: "Ocean", key: "g1", url: "/img/ocean.png"}, {alt: "Forest", key: "g2", url: "/img/forest.png"}];

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
      <h1>Gallery</h1>
      <div>
        ${this.images.map((item) => html`}
          <div>
            <li style="display:flex;flex-direction:column;gap:var(--space-micro)">
              <span>${item.alt.toUpperCase()}</span>
              <small>${item.url}</small>
            </li>
          </div>
        `)}
      </div>
    </div>
    `;
  }
}
