// b2b/src/extension/store.ts
// Extension store dashboard — manage projects, run security scans, build packages.

import { LitElement, html, css, type TemplateResult } from "lit";
import { buildExtension, downloadPackage, type BuildResult } from "./builder.ts";
import { EXTENSION_TEMPLATES } from "./templates.ts";
import type { ExtensionProject, SecurityReport } from "./types.ts";

const STORAGE_KEY = "valoric-b2b-projects";

export class ExtensionStore extends LitElement {
  static styles = css`
    :host { display: block; color: var(--text-primary); }
    .header { display: flex; align-items: center; justify-content: space-between; margin-bottom: 1.5rem; }
    .title { font-size: 1.5rem; font-weight: 700; margin: 0; }
    .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(18rem, 1fr)); gap: 1rem; }
    .card {
      border: 1px solid var(--line);
      border-radius: .5rem;
      padding: 1rem;
      background: var(--surface-raised);
    }
    .card-title { font-size: 1rem; font-weight: 600; margin: 0 0 .25rem; }
    .card-meta { font-size: .75rem; color: var(--text-muted); margin-bottom: .5rem; }
    .score {
      display: inline-flex; align-items: center; gap: .25rem;
      font-size: .75rem; font-weight: 600; padding: .125rem .5rem;
      border-radius: 999px;
    }
    .score.pass { background: color-mix(in oklch, #22c55e 15%, transparent); color: #22c55e; }
    .score.fail { background: color-mix(in oklch, #ef4444 15%, transparent); color: #ef4444; }
    .score.pending { background: color-mix(in oklch, var(--text-muted) 15%, transparent); color: var(--text-muted); }
    .actions { display: flex; gap: .5rem; margin-top: .75rem; }
    .btn {
      flex: 1; padding: .5rem .75rem; border: 0; border-radius: .375rem;
      font-size: .75rem; font-weight: 500; cursor: pointer;
    }
    .btn-primary { background: var(--accent); color: #fff; }
    .btn-secondary { background: transparent; border: 1px solid var(--line); color: var(--text-primary); }
    .btn-danger { background: transparent; border: 1px solid var(--line); color: var(--danger, #ef4444); }
    .empty { text-align: center; padding: 3rem; color: var(--text-muted); }
    .modal-backdrop {
      position: fixed; inset: 0; background: rgba(0,0,0,.5);
      display: grid; place-items: center; z-index: 100;
    }
    .modal {
      background: var(--surface-raised); border: 1px solid var(--line);
      border-radius: .5rem; padding: 1.5rem; width: min(90vw, 28rem);
    }
    .modal-title { font-size: 1.125rem; font-weight: 600; margin: 0 0 1rem; }
    .field { margin-bottom: .75rem; }
    .field label { display: block; font-size: .75rem; color: var(--text-muted); margin-bottom: .25rem; }
    .field input, .field select, .field textarea {
      width: 100%; box-sizing: border-box; padding: .5rem;
      border: 1px solid var(--line); border-radius: .25rem;
      background: var(--surface); color: var(--text-primary); font: inherit;
    }
    .field textarea { min-height: 4rem; resize: vertical; }
    .modal-actions { display: flex; gap: .5rem; margin-top: 1rem; }
    .report { font-size: .75rem; margin-top: .5rem; padding: .5rem; border-radius: .25rem; }
    .report.pass { background: color-mix(in oklch, #22c55e 10%, transparent); }
    .report.fail { background: color-mix(in oklch, #ef4444 10%, transparent); }
    .violation { padding: .25rem 0; }
    .severity { font-weight: 600; text-transform: uppercase; font-size: .625rem; }
    .sev-critical { color: #ef4444; }
    .sev-high { color: #f97316; }
    .sev-medium { color: #eab308; }
    .sev-low { color: var(--text-muted); }
  `;

  static properties = {
    projects: { type: Object },
    showCreate: { type: Boolean },
    showReport: { type: Object },
    newName: { type: String },
    newVersion: { type: String },
    newDescription: { type: String },
    newTemplate: { type: String },
    notice: { type: String },
  };

  projects: ExtensionProject[] = [];
  showCreate = false;
  showReport: ExtensionProject | null = null;
  newName = "";
  newVersion = "1.0.0";
  newDescription = "";
  newTemplate = EXTENSION_TEMPLATES[0]?.id ?? "";
  notice = "";

  connectedCallback(): void {
    super.connectedCallback();
    this.loadProjects();
  }

  private loadProjects(): void {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      this.projects = raw ? JSON.parse(raw) : [];
    } catch {
      this.projects = [];
    }
  }

  private saveProjects(): void {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(this.projects));
    } catch {
      this.notice = "Failed to save projects.";
    }
  }

  private openCreate(): void {
    this.newName = "";
    this.newVersion = "1.0.0";
    this.newDescription = "";
    this.newTemplate = EXTENSION_TEMPLATES[0]?.id ?? "";
    this.showCreate = true;
  }

  private closeCreate(): void {
    this.showCreate = false;
  }

  private createProject(): void {
    if (!this.newName.trim()) {
      this.notice = "Name is required.";
      return;
    }
    try {
      const result = buildExtension({
        templateId: this.newTemplate,
        name: this.newName.trim(),
        version: this.newVersion.trim() || "1.0.0",
        description: this.newDescription.trim(),
      });
      this.projects = [...this.projects, result.project];
      this.saveProjects();
      this.showCreate = false;
      this.notice = `Created "${result.project.name}" — security score ${result.report.score}/100`;
    } catch (e) {
      this.notice = `Build failed: ${e instanceof Error ? e.message : String(e)}`;
    }
  }

  private buildProject(project: ExtensionProject): void {
    try {
      const result = buildExtension({
        templateId: project.template,
        name: project.name,
        version: project.version,
        description: project.description,
        customFiles: project.files,
        customManifest: project.manifest,
      });
      const idx = this.projects.findIndex((p) => p.id === project.id);
      if (idx >= 0) {
        this.projects = [
          ...this.projects.slice(0, idx),
          result.project,
          ...this.projects.slice(idx + 1),
        ];
        this.saveProjects();
      }
      this.notice = `Rebuilt "${project.name}" — ${result.report.summary}`;
    } catch (e) {
      this.notice = `Build failed: ${e instanceof Error ? e.message : String(e)}`;
    }
  }

  private downloadProject(project: ExtensionProject): void {
    try {
      const result = buildExtension({
        templateId: project.template,
        name: project.name,
        version: project.version,
        description: project.description,
        customFiles: project.files,
        customManifest: project.manifest,
      });
      downloadPackage(result);
      this.notice = `Downloaded "${project.name}" package.`;
    } catch (e) {
      this.notice = `Download failed: ${e instanceof Error ? e.message : String(e)}`;
    }
  }

  private deleteProject(project: ExtensionProject): void {
    this.projects = this.projects.filter((p) => p.id !== project.id);
    this.saveProjects();
    this.notice = `Deleted "${project.name}".`;
  }

  private viewReport(project: ExtensionProject): void {
    this.showReport = project;
  }

  private closeReport(): void {
    this.showReport = null;
  }

  private scoreClass(score?: number, passed?: boolean): string {
    if (score === undefined) return "pending";
    return passed ? "pass" : "fail";
  }

  private renderProjectCard(project: ExtensionProject): TemplateResult {
    const report = project.securityReport;
    return html`
      <div class="card">
        <div style="display:flex;justify-content:space-between;align-items:start;">
          <div>
            <h3 class="card-title">${project.name}</h3>
            <div class="card-meta">v${project.version} · ${project.targets.join(", ")}</div>
          </div>
          <span class="score ${this.scoreClass(report?.score, report?.passed)}">
            ${report ? `${report.score}/100` : "—"}
          </span>
        </div>
        ${report
          ? html`<div class="report ${report.passed ? "pass" : "fail"}">
              ${report.summary}
              ${report.violations.length > 0
                ? html`<div style="margin-top:.5rem;">
                    ${report.violations.slice(0, 3).map(
                      (v) => html`<div class="violation">
                        <span class="severity sev-${v.severity}">${v.severity}</span>
                        ${v.message}
                      </div>`
                    )}
                    ${report.violations.length > 3
                      ? html`<div style="margin-top:.25rem;opacity:.7;">
                          +${report.violations.length - 3} more
                        </div>`
                      : ""}
                  </div>`
                : ""}
            </div>`
          : html`<div class="report pending">Not scanned yet.</div>`}
        <div class="actions">
          <button class="btn btn-secondary" @click=${() => this.viewReport(project)}>Report</button>
          <button class="btn btn-primary" @click=${() => this.buildProject(project)}>Build</button>
          <button class="btn btn-secondary" @click=${() => this.downloadProject(project)}>Download</button>
          <button class="btn btn-danger" @click=${() => this.deleteProject(project)}>Delete</button>
        </div>
      </div>
    `;
  }

  private renderCreateModal(): TemplateResult {
    return html`
      <div class="modal-backdrop" @click=${this.closeCreate}>
        <div class="modal" @click=${(e: Event) => e.stopPropagation()}>
          <h2 class="modal-title">New Extension Project</h2>
          <div class="field">
            <label>Project name</label>
            <input .value=${this.newName} @input=${(e: Event) => { this.newName = (e.target as HTMLInputElement).value; }} placeholder="My Extension">
          </div>
          <div class="field">
            <label>Version</label>
            <input .value=${this.newVersion} @input=${(e: Event) => { this.newVersion = (e.target as HTMLInputElement).value; }} placeholder="1.0.0">
          </div>
          <div class="field">
            <label>Description</label>
            <textarea .value=${this.newDescription} @input=${(e: Event) => { this.newDescription = (e.target as HTMLTextAreaElement).value; }} placeholder="What does your extension do?"></textarea>
          </div>
          <div class="field">
            <label>Template</label>
            <select .value=${this.newTemplate} @change=${(e: Event) => { this.newTemplate = (e.target as HTMLSelectElement).value; }}>
              ${EXTENSION_TEMPLATES.map((t) => html`<option value=${t.id}>${t.name} — ${t.description}</option>`)}
            </select>
          </div>
          <div class="modal-actions">
            <button class="btn btn-secondary" @click=${this.closeCreate}>Cancel</button>
            <button class="btn btn-primary" @click=${this.createProject}>Create & Scan</button>
          </div>
        </div>
      </div>
    `;
  }

  private renderReportModal(): TemplateResult {
    if (!this.showReport) return html``;
    const project = this.showReport;
    const report = project.securityReport;
    return html`
      <div class="modal-backdrop" @click=${this.closeReport}>
        <div class="modal" @click=${(e: Event) => e.stopPropagation()} style="width:min(90vw,36rem);">
          <h2 class="modal-title">Security Report — ${project.name}</h2>
          ${report
            ? html`
                <div class="report ${report.passed ? "pass" : "fail"}">
                  <strong>Score: ${report.score}/100</strong> — ${report.summary}
                </div>
                ${report.violations.length > 0
                  ? html`<div style="margin-top:.75rem;">
                      <strong>Violations (${report.violations.length})</strong>
                      ${report.violations.map(
                        (v) => html`<div class="violation" style="border-top:1px solid var(--line);padding-top:.5rem;margin-top:.5rem;">
                          <div><span class="severity sev-${v.severity}">${v.severity}</span> ${v.rule}</div>
                          <div>${v.message}</div>
                          ${v.location ? html`<div style="opacity:.7;font-family:monospace;">${v.location}</div>` : ""}
                        </div>`
                      )}
                    </div>`
                  : html`<div style="margin-top:.75rem;color:#22c55e;">No violations found.</div>`}
                ${report.warnings.length > 0
                  ? html`<div style="margin-top:.75rem;">
                      <strong>Warnings (${report.warnings.length})</strong>
                      ${report.warnings.map(
                        (w) => html`<div class="violation">${w.message}</div>`
                      )}
                    </div>`
                  : ""}
              `
            : html`<div class="report pending">No security report available. Build the project first.</div>`}
          <div class="modal-actions">
            <button class="btn btn-secondary" @click=${this.closeReport}>Close</button>
          </div>
        </div>
      </div>
    `;
  }

  render(): TemplateResult {
    return html`
      <div class="header">
        <h1 class="title">Extension Store</h1>
        <button class="btn btn-primary" @click=${this.openCreate}>+ New Extension</button>
      </div>
      ${this.notice ? html`<div class="card" style="margin-bottom:1rem;">${this.notice}</div>` : ""}
      ${this.projects.length === 0
        ? html`<div class="empty">
            <p>No extension projects yet.</p>
            <p>Click <strong>+ New Extension</strong> to create your first secure extension.</p>
          </div>`
        : html`<div class="grid">${this.projects.map((p) => this.renderProjectCard(p))}</div>`}
      ${this.showCreate ? this.renderCreateModal() : ""}
      ${this.showReport ? this.renderReportModal() : ""}
    `;
  }
}

customElements.define("valoric-extension-store", ExtensionStore);
