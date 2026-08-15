import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() at = "feed";
  @property() posts = [{author: "System", body: "Welcome to Valoric", key: "p0"}, {author: "User", body: "First post", key: "p1"}];

  render() {
    return html`
    <div>
      ${this.at === "one" ? html`
        <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <h1>Post</h1>
          <button type="button" @click=${this.on_back}>Feed</button>
        </div>
    ` : ${this.at === "feed" ? html`
        <div style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <h1>Feed</h1>
          <div>
            ${this.posts.map((item) => html`}
              <div>
                <li style="display:flex;flex-direction:column;gap:var(--space-micro)">
                  <h2>${item.author}</h2>
                  <p>${item.body}</p>
                </li>
              </div>
            `)}
          </div>
          <button type="button" @click=${this.on_open}>Post</button>
        </div>
    ` : html``}}
    </div>

    `;
  }

  on_open() {
    this.at = "one";
  }

  on_back() {
    this.at = "feed";
  }
}
