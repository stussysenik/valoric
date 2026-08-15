import { LitElement, html, css } from 'lit';
import { customElement } from 'lit/decorators.js';

@customElement('app-root')
export class AppRoot extends LitElement {
  static styles = css``;

  @property() none = 0;

  render() {
    return html`
    <div style="display:flex;flex-direction:column;gap:var(--space-between-sections);background-color:var(--paper-0);max-width:var(--measure-wide);padding:var(--space-page);margin-inline:auto">
      <div style="display:flex;flex-direction:column;gap:var(--space-within-group);align-items:center;text-align:center;padding:var(--space-between-sections)">
        <h1 style="color:var(--ink-100);font:var(--type-7);font-family:var(--type-serif);font-weight:var(--weight-light);letter-spacing:var(--track-tight)">Studio</h1>
        <span style="color:var(--ink-30);font:var(--type-1)">—</span>
        <h2 style="color:var(--ink-70);font:var(--type-1);letter-spacing:var(--track-wide)">Design, direction, and software</h2>
      </div>
      <p style="color:var(--ink-50);max-width:var(--measure-narrow);align-items:center;text-align:center;font:var(--type-0);margin-inline:auto">We make things that live on screens — identities that move, publications that read like spaces, and tools that feel like they belong to the people using them.</p>
      <div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:var(--space-between-groups)">
        <figure style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <img src="https://picsum.photos/600/450?img=64" alt="Field Notes" style="border:var(--stroke-hair) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-s)" />
          <small style="color:var(--blue-70);font:var(--type-mono_1);letter-spacing:var(--track-wide)">PROJECT</small>
          <h2 style="color:var(--ink-100);font:var(--type-1);font-weight:var(--weight-med)">Field Notes</h2>
          <small style="color:var(--ink-70);max-width:var(--measure-text);font:var(--type-0);margin-inline:auto">Material studies in colour, type and form for a biannual publication.</small>
        </figure>
        <figure style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <img src="https://picsum.photos/600/450?img=65" alt="Signal System" style="border:var(--stroke-hair) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-s)" />
          <small style="color:var(--red-60);font:var(--type-mono_1);letter-spacing:var(--track-wide)">PROJECT</small>
          <h2 style="color:var(--ink-100);font:var(--type-1);font-weight:var(--weight-med)">Signal System</h2>
          <small style="color:var(--ink-70);max-width:var(--measure-text);font:var(--type-0);margin-inline:auto">Identity, motion and environment for an independent record label.</small>
        </figure>
        <figure style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <img src="https://picsum.photos/600/450?img=66" alt="Long Format" style="border:var(--stroke-hair) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-s)" />
          <small style="color:var(--amber-60);font:var(--type-mono_1);letter-spacing:var(--track-wide)">PROJECT</small>
          <h2 style="color:var(--ink-100);font:var(--type-1);font-weight:var(--weight-med)">Long Format</h2>
          <small style="color:var(--ink-70);max-width:var(--measure-text);font:var(--type-0);margin-inline:auto">Editorial design and art direction for a printed journal on slow living.</small>
        </figure>
        <figure style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <img src="https://picsum.photos/600/450?img=67" alt="Common Ground" style="border:var(--stroke-hair) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-s)" />
          <small style="color:var(--green-60);font:var(--type-mono_1);letter-spacing:var(--track-wide)">PROJECT</small>
          <h2 style="color:var(--ink-100);font:var(--type-1);font-weight:var(--weight-med)">Common Ground</h2>
          <small style="color:var(--ink-70);max-width:var(--measure-text);font:var(--type-0);margin-inline:auto">Wayfinding, signage and digital presence for a civic cultural centre.</small>
        </figure>
        <figure style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <img src="https://picsum.photos/600/450?img=68" alt="Thread" style="border:var(--stroke-hair) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-s)" />
          <small style="color:var(--blue-60);font:var(--type-mono_1);letter-spacing:var(--track-wide)">PROJECT</small>
          <h2 style="color:var(--ink-100);font:var(--type-1);font-weight:var(--weight-med)">Thread</h2>
          <small style="color:var(--ink-70);max-width:var(--measure-text);font:var(--type-0);margin-inline:auto">E-commerce identity and platform design for a materials atelier.</small>
        </figure>
        <figure style="display:flex;flex-direction:column;gap:var(--space-within-group)">
          <img src="https://picsum.photos/600/450?img=69" alt="Assembly" style="border:var(--stroke-hair) solid var(--paper-30);box-shadow:var(--elev-1);max-width:var(--measure-full);border-radius:var(--radius-s)" />
          <small style="color:var(--red-40);font:var(--type-mono_1);letter-spacing:var(--track-wide)">PROJECT</small>
          <h2 style="color:var(--ink-100);font:var(--type-1);font-weight:var(--weight-med)">Assembly</h2>
          <small style="color:var(--ink-70);max-width:var(--measure-text);font:var(--type-0);margin-inline:auto">Conference identity, campaign and live programme for a design gathering.</small>
        </figure>
      </div>
      <small style="color:var(--ink-50);align-items:center;text-align:center;font:var(--type-_1);letter-spacing:var(--track-wide)">Studio — Valoric</small>
    </div>
    `;
  }
}
