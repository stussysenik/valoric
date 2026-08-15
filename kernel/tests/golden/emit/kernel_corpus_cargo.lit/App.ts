import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() none = 0;

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-10);max-width:var(--measure-text);padding:var(--space-page);margin-inline:auto">
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group);align-items:center;text-align:center">
        <h1 style="color:var(--ink-100);font:var(--type-6);font-family:var(--type-serif);font-weight:var(--weight-light)">Studio Cargo</h1>
        <h2 style="color:var(--ink-70);font:var(--type-1);letter-spacing:var(--track-wide)">Design and direction</h2>
      </div>
      <p style="color:var(--ink-50);max-width:var(--measure-narrow);align-items:center;text-align:center;font:var(--type-0);margin-inline:auto">Selected projects, organised as a grid of images with notes on process and material.</p>
      <div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:var(--space-between-groups)">
        <figure style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <img src="https://picsum.photos/400/300?img=1" alt="Field Notes" style="border:var(--stroke-thin) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-m)" />
          <h2 style="color:var(--ink-100);font:var(--type-0);font-weight:var(--weight-med)">Field Notes</h2>
          <small style="color:var(--ink-50);font:var(--type-_1)">Material studies in colour and form</small>
        </figure>
        <figure style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <img src="https://picsum.photos/400/300?img=2" alt="Signal System" style="border:var(--stroke-thin) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-m)" />
          <h2 style="color:var(--ink-100);font:var(--type-0);font-weight:var(--weight-med)">Signal System</h2>
          <small style="color:var(--ink-50);font:var(--type-_1)">Identity and motion for a record label</small>
        </figure>
        <figure style="display:flex;flex-direction:column;gap:var(--space-micro)">
          <img src="https://picsum.photos/400/300?img=3" alt="Long Format" style="border:var(--stroke-thin) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-m)" />
          <h2 style="color:var(--ink-100);font:var(--type-0);font-weight:var(--weight-med)">Long Format</h2>
          <small style="color:var(--ink-50);font:var(--type-_1)">Editorial layout for a printed run</small>
        </figure>
      </div>
      <small style="color:var(--ink-50);font:var(--type-_1)">Built with Valoric</small>
    </div>
    `;
  }
}
