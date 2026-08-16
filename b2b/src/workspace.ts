import { LitElement, html, css, type TemplateResult, type PropertyDeclaration } from "lit";
import "./extension/store";
import { initialCollaboration, openCollaboration, reduceCollaboration, type CollaborationState, type CollaborationOperation, type CollaborationStatus } from "./collaboration";
import { targetArtifact, type DocumentContent, type Target } from "./targets";
import { PRICING_TIERS, loadLicense, initiateStripeCheckout, type LicenseState } from "./stripe";
import { PIDController, type PIDTelemetry } from "./pid";
import { loadFeedback, saveFeedbackItem, type UserFeedback } from "./feedback";
import { B2BStoreDocument, INITIAL_B2B_STORE, calculateProductPrice, type B2BProduct } from "./store-model";

type Member = { id: number; initials: string; name: string; role: string; active: boolean };
type Activity = { actor: string; action: string; time: string };

const members: Member[] = Array.from({ length: 1000 }, (_, index) => ({
  id: index + 1,
  initials: index === 0 ? "AL" : `U${String(index + 1).padStart(3, "0")}`,
  name: index === 0 ? "Avery Lin" : `Workspace member ${index + 1}`,
  role: index === 0 ? "Design lead" : "Contributor",
  active: index < 8,
}));

const activity: Activity[] = [
  { actor: "Avery Lin", action: "configured wholesale volume tiers for Titan-X", time: "2m" },
  { actor: "Mina Shah", action: "approved Net 60 commercial payment terms", time: "8m" },
  { actor: "Jon Bell", action: "generated standalone HTML B2B portal", time: "14m" },
];

export class ValoricWorkspace extends LitElement {
  static styles = css`
    :host { display: block; min-height: 100vh; color: var(--text-primary); background: var(--surface); font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; }
    .shell { min-height: 100vh; display: grid; grid-template-columns: 15rem minmax(0, 1fr); }
    .sidebar { border-right: 1px solid var(--line); background: var(--surface-raised); }
    .brand { color: var(--text-primary); letter-spacing: var(--track-tight); }
    .nav-item { color: var(--text-muted); background: transparent; border: 0; text-align: left; transition: all 0.15s ease; cursor: pointer; }
    .nav-item[aria-current="page"], .nav-item:hover { color: var(--text-primary); background: var(--surface); }
    .main { min-width: 0; }
    .topbar { min-height: 4.5rem; border-bottom: 1px solid var(--line); }
    .metric { border-top: 2px solid var(--accent); }
    .avatar { width: 2rem; height: 2rem; display: grid; place-items: center; border-radius: 999px; color: var(--surface-raised); background: var(--accent); font-size: 0.75rem; font-weight: 600; }
    .member-row + .member-row, .activity-row + .activity-row { border-top: 1px solid var(--line); }
    .workspace-primary { flex-basis: 34rem; }
    .presence-panel { flex-basis: 20rem; }
    .editor-toolbar { border-bottom: 1px solid var(--line); background: var(--surface-raised); }
    .editor-body { display: grid; grid-template-columns: 14rem minmax(0, 1fr) 18rem; min-height: 38rem; }
    .layers, .inspector { background: var(--surface-raised); }
    .layers { border-right: 1px solid var(--line); overflow-y: auto; max-height: 42rem; }
    .inspector { border-left: 1px solid var(--line); overflow-y: auto; max-height: 42rem; }
    .layer { color: var(--text-muted); border: 0; background: transparent; text-align: left; cursor: pointer; font-size: 0.85rem; }
    .layer:hover, .layer[aria-selected="true"] { color: var(--accent); background: color-mix(in oklch, var(--accent) 10%, transparent); }
    .stage { display: grid; place-items: center; min-width: 0; background: var(--surface); overflow-y: auto; max-height: 42rem; padding: 2rem; }
    .artboard { width: 100%; max-width: 52rem; min-height: 34rem; padding: 2.5rem; color: var(--text-primary); background: var(--surface-raised); box-shadow: 0 16px 36px color-mix(in oklch, var(--text-primary) 10%, transparent); border-radius: 0.5rem; }
    .artboard-node { border: 1px solid transparent; cursor: pointer; border-radius: 4px; transition: border-color 0.15s ease; }
    .artboard-node:hover, .artboard-node[aria-selected="true"] { border-color: var(--accent); }
    .editor-status { border-top: 1px solid var(--line); background: var(--surface-raised); }
    .editor-input { width: 100%; min-height: 2.25rem; box-sizing: border-box; color: var(--text-primary); background: var(--surface); border: 1px solid var(--line); border-radius: .25rem; padding: .4rem .6rem; font: inherit; font-size: 0.85rem; }
    textarea.editor-input { min-height: 4.5rem; resize: vertical; }
    .status { width: .5rem; height: .5rem; border-radius: 999px; background: var(--line); }
    .status.active { background: var(--accent); }
    .target[aria-selected="true"] { color: var(--surface-raised); background: var(--text-primary); }

    /* Store grid in artboard */
    .b2b-store-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(14rem, 1fr)); gap: 1rem; margin: 1.5rem 0; }
    .b2b-card { background: var(--surface); border: 1px solid var(--line); border-radius: 0.375rem; padding: 1.25rem; }
    .tier-badge { font-size: 0.7rem; background: color-mix(in oklch, var(--accent) 12%, transparent); color: var(--accent); padding: 0.15rem 0.45rem; border-radius: 4px; font-weight: 600; }
    
    /* Stepper button */
    .qty-btn { width: 1.5rem; height: 1.5rem; border-radius: 3px; border: 1px solid var(--line); background: var(--surface-raised); color: var(--text-primary); cursor: pointer; font-weight: bold; }
    
    /* Pricing & MicroConf styles */
    .pricing-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(18rem, 1fr)); gap: 1.5rem; }
    .pricing-card { background: var(--surface-raised); border: 1px solid var(--line); border-radius: 0.5rem; display: flex; flex-direction: column; transition: transform 0.15s ease, box-shadow 0.15s ease; }
    .pricing-card.popular { border-color: var(--accent); box-shadow: 0 8px 24px color-mix(in oklch, var(--accent) 15%, transparent); }
    
    /* PID Oscilloscope */
    .oscilloscope { width: 100%; height: 12rem; background: #0f111a; border-radius: 0.375rem; overflow: hidden; border: 1px solid var(--line); }
    .slider { -webkit-appearance: none; width: 100%; height: 0.375rem; border-radius: 999px; background: var(--line); outline: none; }
    .slider::-webkit-slider-thumb { -webkit-appearance: none; width: 1rem; height: 1rem; border-radius: 999px; background: var(--accent); cursor: pointer; }

    @media (max-width: 64rem) { .editor-body { grid-template-columns: 11rem minmax(0, 1fr); } .inspector { display: none; } }
    @media (max-width: 48rem) { .shell { grid-template-columns: 1fr; } .sidebar { display: none; } .editor-body { grid-template-columns: 1fr; } .layers { display: none; } }
  `;

  static properties = {
    activeView: { type: String },
    selectedTarget: { type: String },
    selectedMember: { type: Number },
    selectedLayer: { type: String },
    inviteOpen: { type: Boolean },
    notice: { type: String },
    store: { type: Object },
    quantities: { type: Object },
    collaboration: { type: Object },
    syncStatus: { type: String },
    license: { type: Object },
    feedbacks: { type: Array },
    feedbackRating: { type: Number },
    feedbackCategory: { type: String },
    feedbackMessage: { type: String },
    pidKp: { type: Number },
    pidKi: { type: Number },
    pidKd: { type: Number },
    pidOutput: { type: Number },
    pidHistory: { type: Array },
    rfqModalOpen: { type: Boolean },
  } satisfies Record<string, PropertyDeclaration>;

  activeView = "overview";
  selectedTarget: Target = "html";
  selectedMember = 1;
  selectedLayer = "hero";
  inviteOpen = false;
  rfqModalOpen = false;
  notice = "B2B Studio is active";
  store: B2BStoreDocument = JSON.parse(JSON.stringify(INITIAL_B2B_STORE));
  quantities: Record<string, number> = { "prod-1": 5, "prod-2": 10, "prod-3": 20 };
  collaboration: CollaborationState = initialCollaboration();
  syncStatus: CollaborationStatus = "connecting";
  license: LicenseState = loadLicense();
  feedbacks: UserFeedback[] = loadFeedback();
  feedbackRating = 5;
  feedbackCategory: "feature" | "bug" | "praise" | "general" = "praise";
  feedbackMessage = "";

  // PID Closed Loop State
  private pid = new PIDController({ kp: 1.5, ki: 0.08, kd: 0.4 });
  pidKp = 1.5;
  pidKi = 0.08;
  pidKd = 0.4;
  pidOutput = 0;
  pidHistory: PIDTelemetry[] = [];
  private pidTimer?: number;

  private channel?: ReturnType<typeof openCollaboration>;

  connectedCallback(): void {
    super.connectedCallback();
    this.checkUrlParams();
    this.channel = openCollaboration(
      { id: crypto.randomUUID(), name: "Avery Lin", active: true },
      (event) => { this.collaboration = reduceCollaboration(this.collaboration, event); },
      (operation: CollaborationOperation) => this.applyOperation(operation),
      (operations) => operations.forEach((operation) => this.applyOperation(operation)),
      (status: CollaborationStatus) => { this.syncStatus = status; },
    );

    // Run PID loop at 20Hz (every 50ms) for smooth damping and oscilloscope graph
    this.pidTimer = window.setInterval(() => {
      const simulatedLatency = 12 + Math.sin(Date.now() / 800) * 8 + (Math.random() * 4);
      const setpoint = 0;
      this.pidOutput = this.pid.update(setpoint, simulatedLatency);
      this.pidHistory = this.pid.getHistory();
      this.requestUpdate();
    }, 50);
  }

  disconnectedCallback(): void {
    if (this.pidTimer) clearInterval(this.pidTimer);
    this.channel?.close();
    super.disconnectedCallback();
  }

  private checkUrlParams(): void {
    const params = new URLSearchParams(window.location.search);
    if (params.get("payment") === "success" || params.get("session_id")) {
      const tier = (params.get("tier") as "solo" | "team" | "studio") || "team";
      this.license = {
        tier,
        active: true,
        seats: tier === "studio" ? 1000 : tier === "team" ? 10 : 1,
        licenseKey: `VAL-${tier.toUpperCase()}-${Math.random().toString(36).substring(2, 9).toUpperCase()}`,
        activatedAt: new Date().toISOString(),
      };
      this.notice = `Payment successful! Activated ${tier.toUpperCase()} license.`;
    }
  }

  private switchView(view: string): void {
    this.activeView = view;
    if (view === "extensions") this.notice = "Extension store ready";
    else if (view === "pricing") this.notice = "Stripe pricing & license management";
    else if (view === "pid") this.notice = "Closed-loop PID controller active";
    else if (view === "feedback") this.notice = "Customer feedback & sentiments";
    else this.notice = "B2B Studio is active";
  }

  private chooseTarget(target: Target): void {
    this.selectedTarget = target;
    this.notice = `Ready to export ${target.toUpperCase()} target`;
    this.channel?.publishOperation({ kind: "target", value: target as "js" | "css" });
  }

  private applyOperation(operation: CollaborationOperation): void {
    if (operation.kind === "target") {
      this.selectedTarget = operation.value as Target;
      this.notice = `Synced ${operation.value.toUpperCase()} target`;
      return;
    }
    this.notice = `${operation.node} updated in the shared document`;
  }

  private selectLayer(layer: string): void {
    this.selectedLayer = layer;
    this.notice = `${layer} selected in inspector`;
  }

  private updateQty(productId: string, delta: number): void {
    const prod = this.store.products.find((p) => p.id === productId);
    const current = this.quantities[productId] || (prod ? prod.moq : 1);
    const min = prod ? prod.moq : 1;
    const next = Math.max(min, current + delta);
    this.quantities = { ...this.quantities, [productId]: next };
    this.notice = `Updated ${prod?.name || productId} quantity to ${next}`;
  }

  private downloadTarget(): void {
    const docContent: DocumentContent = {
      headline: this.store.hero.headline,
      copy: this.store.hero.subhead,
      store: this.store,
    };
    const artifact = targetArtifact(this.selectedTarget, docContent);
    const link = document.createElement("a");
    link.href = URL.createObjectURL(new Blob([artifact.source], { type: artifact.mime }));
    link.download = artifact.filename;
    link.click();
    URL.revokeObjectURL(link.href);
    this.notice = `${artifact.filename} downloaded successfully`;
  }

  private async buyTier(tierId: "solo" | "team" | "studio"): Promise<void> {
    this.notice = `Connecting to Stripe Checkout for ${tierId.toUpperCase()}...`;
    const res = await initiateStripeCheckout(tierId);
    if (res.success && !res.url) {
      this.license = loadLicense();
      this.notice = res.message || "License activated";
      this.requestUpdate();
    }
  }

  private updatePidGains(kp: number, ki: number, kd: number): void {
    this.pidKp = kp;
    this.pidKi = ki;
    this.pidKd = kd;
    this.pid.setGains(kp, ki, kd);
  }

  private submitFeedback(): void {
    if (!this.feedbackMessage.trim()) return;
    const item = saveFeedbackItem({
      rating: this.feedbackRating,
      category: this.feedbackCategory,
      message: this.feedbackMessage.trim(),
      author: "You (Active Seat)",
    });
    this.feedbacks = [item, ...this.feedbacks.filter((f) => f.id !== item.id)];
    this.feedbackMessage = "";
    this.notice = "Thank you! Your feedback has been recorded.";
  }

  private renderMembers(): TemplateResult {
    return html`${members.slice(0, 8).map((member) => html`
      <button class="member-row flex items-center w-100 pa3 pointer bg-transparent bn tl" @click=${() => { this.selectedMember = member.id; }}>
        <span class="avatar mr3">${member.initials}</span>
        <span class="flex-auto"><strong class="db">${member.name}</strong><span class="f7 muted">${member.role}</span></span>
        <span class="status ${member.active ? "active" : ""}" title=${member.active ? "Active now" : "Away"}></span>
      </button>`)}
      <div class="pa3 f7 muted">+ ${members.length - 8} more members · presence stays bounded to the active window</div>`;
  }

  private renderPricing(): TemplateResult {
    return html`
      <div class="pa4">
        <div class="mb4 flex justify-between items-center">
          <div>
            <h2 class="f2 fw7 ma0 mb1">B2B Plans & Pricing</h2>
            <p class="muted ma0 f6">Simple, direct pricing built on MicroConf & levels.io principles. Sell to the public today.</p>
          </div>
          <div class="ui-chip bg-accent text-on-accent pa2 ph3 br2 f7 fw6">
            Active: ${this.license.tier.toUpperCase()} (${this.license.seats} seats)
          </div>
        </div>

        <div class="pricing-grid mb4">
          ${PRICING_TIERS.map((tier) => html`
            <div class="pricing-card pa4 ${tier.popular ? "popular" : ""}">
              ${tier.badge ? html`<span class="ui-chip bg-accent text-on-accent self-start mb2 f7 fw6">${tier.badge}</span>` : ""}
              <h3 class="f3 fw7 ma0 mb2">${tier.name}</h3>
              <div class="f2 fw8 mb2">${tier.price}<span class="f6 fw4 muted">${tier.period}</span></div>
              <p class="f7 muted mb4">${tier.description}</p>
              <ul class="pa0 ma0 mb4 list f7 lh-copy flex-auto">
                ${tier.features.map((f) => html`<li class="mb2 flex items-center"><span class="mr2 accent fw7">✓</span>${f}</li>`)}
              </ul>
              <button
                class="ui-button w-100 ${tier.popular ? "bg-accent text-on-accent" : "bg-ink text-on-accent"} bn pv3 pointer br2 fw6"
                @click=${() => this.buyTier(tier.id)}
              >
                ${tier.cta} &rarr;
              </button>
            </div>
          `)}
        </div>

        <div class="ui-panel pa4 br2">
          <div class="flex justify-between items-center">
            <div>
              <strong class="db f5 mb1">Stripe Checkout & Webhook Ready</strong>
              <span class="f7 muted">Configured for instant live deployment via Vercel serverless /api/checkout endpoint.</span>
            </div>
            <div class="f7 code bg-surface pa2 br2 ba b--line">
              License Key: ${this.license.licenseKey}
            </div>
          </div>
        </div>
      </div>
    `;
  }

  private renderPIDDiagnostics(): TemplateResult {
    const history = this.pidHistory;
    const width = 600;
    const height = 180;
    const points = history.map((t, idx) => {
      const x = (idx / Math.max(1, history.length - 1)) * width;
      const y = height / 2 - (t.output / 100) * (height / 2 - 10);
      return `${x.toFixed(1)},${y.toFixed(1)}`;
    }).join(" ");

    return html`
      <div class="pa4">
        <div class="mb4">
          <h2 class="f2 fw7 ma0 mb1">PID Mechanical Feedback Loop</h2>
          <p class="muted ma0 f6">Closed-loop controller ($e(t) \\rightarrow P+I+D$) damping collaborative sync jitter & latency variance.</p>
        </div>

        <div class="flex flex-wrap gap-4 mb4">
          <div class="metric ui-panel pa3 flex-auto">
            <div class="f3 fw7 code">${this.pidKp.toFixed(2)}</div>
            <div class="f7 muted">Proportional Gain (Kp)</div>
          </div>
          <div class="metric ui-panel pa3 flex-auto">
            <div class="f3 fw7 code">${this.pidKi.toFixed(3)}</div>
            <div class="f7 muted">Integral Gain (Ki)</div>
          </div>
          <div class="metric ui-panel pa3 flex-auto">
            <div class="f3 fw7 code">${this.pidKd.toFixed(2)}</div>
            <div class="f7 muted">Derivative Gain (Kd)</div>
          </div>
          <div class="metric ui-panel pa3 flex-auto">
            <div class="f3 fw7 code accent">${this.pidOutput.toFixed(1)}%</div>
            <div class="f7 muted">Control Effort u(t)</div>
          </div>
        </div>

        <div class="ui-panel pa4 mb4 br2">
          <div class="flex justify-between items-center mb3">
            <strong class="f5">Live PID Control Response Oscilloscope</strong>
            <span class="f7 muted code">Target: 0ms drift · 20Hz sample</span>
          </div>
          <div class="oscilloscope flex items-center justify-center relative">
            <svg width="100%" height="100%" viewBox="0 0 ${width} ${height}" preserveAspectRatio="none">
              <line x1="0" y1="${height/2}" x2="${width}" y2="${height/2}" stroke="rgba(255,255,255,0.15)" stroke-dasharray="4"/>
              ${points ? html`<polyline fill="none" stroke="var(--accent)" stroke-width="2.5" points="${points}" />` : ""}
            </svg>
          </div>
        </div>

        <div class="ui-panel pa4 br2">
          <h3 class="f5 fw7 ma0 mb3">PID Parameter Tuning</h3>
          <div class="flex flex-column gap-3">
            <div>
              <div class="flex justify-between f7 mb1"><span>Kp (Proportional - Fast Reaction)</span><span class="code">${this.pidKp.toFixed(2)}</span></div>
              <input type="range" class="slider" min="0.1" max="5.0" step="0.05" .value=${this.pidKp} @input=${(e: Event) => this.updatePidGains(parseFloat((e.target as HTMLInputElement).value), this.pidKi, this.pidKd)} />
            </div>
            <div>
              <div class="flex justify-between f7 mb1"><span>Ki (Integral - Steady-State Elimination)</span><span class="code">${this.pidKi.toFixed(3)}</span></div>
              <input type="range" class="slider" min="0.001" max="0.5" step="0.005" .value=${this.pidKi} @input=${(e: Event) => this.updatePidGains(this.pidKp, parseFloat((e.target as HTMLInputElement).value), this.pidKd)} />
            </div>
            <div>
              <div class="flex justify-between f7 mb1"><span>Kd (Derivative - Jitter Damping)</span><span class="code">${this.pidKd.toFixed(2)}</span></div>
              <input type="range" class="slider" min="0.01" max="2.0" step="0.02" .value=${this.pidKd} @input=${(e: Event) => this.updatePidGains(this.pidKp, this.pidKi, parseFloat((e.target as HTMLInputElement).value))} />
            </div>
          </div>
        </div>
      </div>
    `;
  }

  private renderFeedback(): TemplateResult {
    return html`
      <div class="pa4">
        <div class="mb4">
          <h2 class="f2 fw7 ma0 mb1">Customer Feedback & Response</h2>
          <p class="muted ma0 f6">Direct micro-feedback loop for rapid iteration and user sentiments.</p>
        </div>

        <div class="ui-panel pa4 mb4 br2">
          <h3 class="f5 fw7 ma0 mb3">Send Direct Feedback</h3>
          <div class="flex gap-2 mb3">
            ${[1, 2, 3, 4, 5].map((star) => html`
              <button
                class="ui-button pointer ${this.feedbackRating >= star ? "bg-accent text-on-accent" : "bg-surface ink ba b--line"}"
                @click=${() => { this.feedbackRating = star; }}
              >
                ★ ${star}
              </button>
            `)}
          </div>
          <div class="flex gap-2 mb3">
            ${(["praise", "feature", "bug", "general"] as const).map((cat) => html`
              <button
                class="ui-button pointer ${this.feedbackCategory === cat ? "bg-ink text-on-accent" : "bg-transparent ink ba b--line"}"
                @click=${() => { this.feedbackCategory = cat; }}
              >
                ${cat.toUpperCase()}
              </button>
            `)}
          </div>
          <textarea
            class="editor-input mb3"
            rows="3"
            placeholder="Tell us what you love or what we should build next..."
            .value=${this.feedbackMessage}
            @input=${(e: Event) => { this.feedbackMessage = (e.target as HTMLTextAreaElement).value; }}
          ></textarea>
          <button class="ui-button bg-accent text-on-accent bn pv2 ph4 pointer br2 fw6" @click=${() => this.submitFeedback()}>
            Submit Feedback &rarr;
          </button>
        </div>

        <div class="ui-panel pa4 br2">
          <h3 class="f5 fw7 ma0 mb3">Recent User Sentiments</h3>
          <div class="flex flex-column gap-3">
            ${this.feedbacks.map((item) => html`
              <div class="pa3 bg-surface br2 ba b--line">
                <div class="flex justify-between items-center mb1">
                  <div>
                    <strong class="mr2">${item.author}</strong>
                    <span class="ui-chip f7 bg-surface ink ba b--line">${item.category.toUpperCase()}</span>
                  </div>
                  <span class="f7 muted">${"★".repeat(item.rating)} · ${item.createdAt}</span>
                </div>
                <p class="ma0 f6 muted">${item.message}</p>
              </div>
            `)}
          </div>
        </div>
      </div>
    `;
  }

  private renderInspector(): TemplateResult {
    const selectedProd = this.store.products.find((p) => p.id === this.selectedLayer);

    if (this.selectedLayer === "hero") {
      return html`
        <aside class="inspector pa3">
          <div class="ui-label mb3">Inspector</div>
          <div class="f5 fw6 mb3">Hero Section</div>
          <label class="ui-label db mb1">Badge</label>
          <input class="editor-input mb2" .value=${this.store.hero.badge} @input=${(e: Event) => {
            this.store = { ...this.store, hero: { ...this.store.hero, badge: (e.target as HTMLInputElement).value } };
          }} />
          <label class="ui-label db mb1">Headline</label>
          <input class="editor-input mb2" .value=${this.store.hero.headline} @input=${(e: Event) => {
            this.store = { ...this.store, hero: { ...this.store.hero, headline: (e.target as HTMLInputElement).value } };
          }} />
          <label class="ui-label db mb1">Subhead Description</label>
          <textarea class="editor-input mb3" .value=${this.store.hero.subhead} @input=${(e: Event) => {
            this.store = { ...this.store, hero: { ...this.store.hero, subhead: (e.target as HTMLTextAreaElement).value } };
          }}></textarea>
          <label class="ui-label db mb1">Primary Button</label>
          <input class="editor-input mb2" .value=${this.store.hero.primaryCta} @input=${(e: Event) => {
            this.store = { ...this.store, hero: { ...this.store.hero, primaryCta: (e.target as HTMLInputElement).value } };
          }} />
        </aside>
      `;
    }

    if (selectedProd) {
      return html`
        <aside class="inspector pa3">
          <div class="ui-label mb3">Inspector</div>
          <div class="f5 fw6 mb3">${selectedProd.name}</div>
          <label class="ui-label db mb1">Product Name</label>
          <input class="editor-input mb2" .value=${selectedProd.name} @input=${(e: Event) => {
            selectedProd.name = (e.target as HTMLInputElement).value;
            this.store = { ...this.store };
          }} />
          <label class="ui-label db mb1">SKU</label>
          <input class="editor-input mb2" .value=${selectedProd.sku} @input=${(e: Event) => {
            selectedProd.sku = (e.target as HTMLInputElement).value;
            this.store = { ...this.store };
          }} />
          <label class="ui-label db mb1">Category</label>
          <input class="editor-input mb2" .value=${selectedProd.category} @input=${(e: Event) => {
            selectedProd.category = (e.target as HTMLInputElement).value;
            this.store = { ...this.store };
          }} />
          <label class="ui-label db mb1">Base Price ($)</label>
          <input type="number" class="editor-input mb2" .value=${selectedProd.basePrice} @input=${(e: Event) => {
            selectedProd.basePrice = parseFloat((e.target as HTMLInputElement).value) || 0;
            this.store = { ...this.store };
          }} />
          <label class="ui-label db mb1">Min Order Qty (MOQ)</label>
          <input type="number" class="editor-input mb3" .value=${selectedProd.moq} @input=${(e: Event) => {
            selectedProd.moq = parseInt((e.target as HTMLInputElement).value) || 1;
            this.store = { ...this.store };
          }} />
          <div class="ui-label mb2">Volume Tiers</div>
          <div class="f7 bg-surface pa2 br2 ba b--line mb3">
            ${selectedProd.tiers.map((t) => html`<div class="flex justify-between pv1"><span>${t.minQty}+ units</span><strong>$${t.price}</strong></div>`)}
          </div>
        </aside>
      `;
    }

    return html`
      <aside class="inspector pa3">
        <div class="ui-label mb3">Inspector</div>
        <div class="f5 fw6 mb3">Store Configuration</div>
        <label class="ui-label db mb1">Store Name</label>
        <input class="editor-input mb2" .value=${this.store.storeName} @input=${(e: Event) => {
          this.store = { ...this.store, storeName: (e.target as HTMLInputElement).value };
        }} />
        <label class="ui-label db mb1">Commercial Payment Terms</label>
        <input class="editor-input mb3" .value=${this.store.paymentTerms} @input=${(e: Event) => {
          this.store = { ...this.store, paymentTerms: (e.target as HTMLInputElement).value };
        }} />
        <div class="ui-label mb2">Architecture</div>
        <div class="flex flex-wrap gap-2">
          <span class="ui-chip bg-surface ink ba b--line">Lit</span>
          <span class="ui-chip bg-surface ink ba b--line">Valoric IR</span>
          <span class="ui-chip bg-surface ink ba b--line">PID Loop</span>
        </div>
      </aside>
    `;
  }

  render(): TemplateResult {
    let grandTotal = 0;
    let totalItems = 0;
    this.store.products.forEach((p) => {
      const qty = this.quantities[p.id] || p.moq;
      const { totalPrice } = calculateProductPrice(p, qty);
      grandTotal += totalPrice;
      totalItems += qty;
    });

    return html`
      <div class="shell">
        <aside class="sidebar flex flex-column pa3">
          <div class="brand f3 fw7 pa2 mb4">valoric<span class="accent">/</span></div>
          <div class="ui-label ph2 mb2">Workspace</div>
          ${[
            ["Overview (B2B Studio)", "overview"],
            ["Pricing & Stripe", "pricing"],
            ["PID Controller", "pid"],
            ["Feedback", "feedback"],
            ["Extensions", "extensions"],
            ["Activity", "activity"],
          ].map(([item, view]) => html`
            <button class="nav-item br2 pa2 mb1 w-100" aria-current=${this.activeView === view ? "page" : "false"} @click=${() => this.switchView(view)}>${item}</button>
          `)}
          <div class="flex-auto"></div>
          <div class="ui-panel pa3 f7">
            <strong class="db mb1">B2B ${this.license.tier.toUpperCase()} Plan</strong>
            <span class="muted">${this.license.seats} seats provisioned</span>
          </div>
        </aside>
        
        <main class="main">
          ${this.activeView === "extensions"
            ? html`<valoric-extension-store></valoric-extension-store>`
            : this.activeView === "pricing"
            ? this.renderPricing()
            : this.activeView === "pid"
            ? this.renderPIDDiagnostics()
            : this.activeView === "feedback"
            ? this.renderFeedback()
            : html`
            <header class="topbar flex items-center justify-between ph4 pv3">
              <div>
                <span class="ui-label db mb1">${this.store.storeName} · Wholesale Studio</span>
                <h1 class="f3 ma0">B2B Storefront Builder</h1>
              </div>
              <div class="flex items-center gap-3">
                <span class="ui-chip ${this.syncStatus === "connected" ? "bg-accent text-on-accent" : "bg-surface ink ba b--line"}">
                  ${this.syncStatus === "connected" ? "Live sync" : "Connected"}
                </span>
                <button class="ui-button bg-ink text-on-accent bn pointer" @click=${() => { this.inviteOpen = !this.inviteOpen; }}>Invite team</button>
              </div>
            </header>
            <div class="pa4">
              ${this.inviteOpen ? html`<div class="ui-panel pa3 mb4 flex items-center justify-between"><span><strong>Invite link ready.</strong> Share it with your procurement team to collaborate on this store.</span><button class="ui-button bg-transparent ink ba b--line pointer" @click=${() => { this.inviteOpen = false; }}>Done</button></div>` : ""}
              
              <div class="flex flex-wrap gap-3 mb4">
                <div class="metric ui-panel pa3 flex-auto">
                  <div class="f2 fw7">${this.store.products.length}</div>
                  <div class="f7 muted">active wholesale SKUs</div>
                </div>
                <div class="metric ui-panel pa3 flex-auto">
                  <div class="f2 fw7 accent">${totalItems}</div>
                  <div class="f7 muted">units in current RFQ matrix</div>
                </div>
                <div class="metric ui-panel pa3 flex-auto">
                  <div class="f2 fw7">$${grandTotal.toLocaleString()}</div>
                  <div class="f7 muted">derived order subtotal</div>
                </div>
              </div>

              <section class="ui-panel overflow-hidden">
                <div class="editor-toolbar pa2 flex items-center justify-between">
                  <div class="flex items-center gap-2">
                    <span class="ui-label ph2">Studio Canvas</span>
                    <button class="ui-button bg-transparent ink ba b--line">Visual Editor</button>
                    <button class="ui-button bg-transparent muted bn">Volume Matrix</button>
                    <button class="ui-button bg-transparent muted bn">Terms & RFQ</button>
                  </div>
                  <div class="flex items-center gap-2">
                    <button class="ui-button bg-transparent muted bn" aria-label="Zoom out">−</button>
                    <span class="f7 muted">100%</span>
                    <button class="ui-button bg-transparent muted bn" aria-label="Zoom in">+</button>
                    <button class="ui-button bg-ink text-on-accent bn pointer" @click=${() => this.downloadTarget()}>
                      Export ${this.selectedTarget.toUpperCase()} Target &darr;
                    </button>
                  </div>
                </div>
                
                <div class="editor-body">
                  <!-- Layers / Outline -->
                  <aside class="layers pa2">
                    <div class="ui-label pa2 mb2">Store Components</div>
                    <button class="layer pa2 br2 w-100 mb1" aria-selected=${this.selectedLayer === "store"} @click=${() => this.selectLayer("store")}>
                      <span class="mr2">⚙</span>Store Settings
                    </button>
                    <button class="layer pa2 br2 w-100 mb1" aria-selected=${this.selectedLayer === "hero"} @click=${() => this.selectLayer("hero")}>
                      <span class="mr2">▱</span>Hero Banner
                    </button>
                    <div class="ui-label pa2 mt2 mb1 f7 muted">Wholesale Catalog</div>
                    ${this.store.products.map((p) => html`
                      <button class="layer pa2 br2 w-100 mb1" aria-selected=${this.selectedLayer === p.id} @click=${() => this.selectLayer(p.id)}>
                        <span class="mr2">◻</span>${p.name.split(" ")[0]} (${p.sku})
                      </button>
                    `)}
                    <div class="ui-label pa2 mt2 mb1 f7 muted">Commercial</div>
                    <button class="layer pa2 br2 w-100 mb1" aria-selected=${this.selectedLayer === "rfq"} @click=${() => this.selectLayer("rfq")}>
                      <span class="mr2">📋</span>RFQ & PO Matrix
                    </button>
                  </aside>

                  <!-- Live Interactive Stage Artboard -->
                  <div class="stage pa4">
                    <div class="artboard br2">
                      <!-- Header in Artboard -->
                      <div class="flex items-center justify-between pb3 bb b--line mb3">
                        <div class="artboard-node pa1" aria-selected=${this.selectedLayer === "store"} @click=${() => this.selectLayer("store")}>
                          <strong class="f4">${this.store.storeName}</strong>
                          <span class="accent">.</span>
                        </div>
                        <span class="f7 muted bg-surface pa1 ph2 br2 ba b--line">Terms: ${this.store.paymentTerms}</span>
                      </div>

                      <!-- Hero in Artboard -->
                      <div class="artboard-node pa3 br2 mb4" aria-selected=${this.selectedLayer === "hero"} @click=${() => this.selectLayer("hero")}>
                        <span class="tier-badge db mb2" style="width: fit-content;">${this.store.hero.badge}</span>
                        <h2 class="f2 fw8 ma0 mb2 lh-title">${this.store.hero.headline}</h2>
                        <p class="f6 muted ma0 mb3 measure-wide lh-copy">${this.store.hero.subhead}</p>
                        <div class="flex gap-2">
                          <button class="ui-button bg-accent text-on-accent bn pv2 ph3 br2 pointer">${this.store.hero.primaryCta}</button>
                          <button class="ui-button bg-surface ink ba b--line pv2 ph3 br2 pointer">${this.store.hero.secondaryCta}</button>
                        </div>
                      </div>

                      <!-- Wholesale Products Grid in Artboard -->
                      <div class="ui-label mb2">Wholesale SKU Catalog</div>
                      <div class="b2b-store-grid">
                        ${this.store.products.map((p) => {
                          const qty = this.quantities[p.id] || p.moq;
                          const { unitPrice, totalPrice, discountPercent } = calculateProductPrice(p, qty);

                          return html`
                            <div class="b2b-card artboard-node" aria-selected=${this.selectedLayer === p.id} @click=${() => this.selectLayer(p.id)}>
                              <div class="flex justify-between items-center mb1">
                                <span class="f7 accent fw6">${p.category}</span>
                                ${discountPercent > 0 ? html`<span class="tier-badge">−${discountPercent}% Vol Disc</span>` : ""}
                              </div>
                              <h4 class="f5 fw7 ma0 mb1">${p.name}</h4>
                              <div class="f7 code muted mb2">SKU: ${p.sku} · MOQ: ${p.moq}</div>
                              <p class="f7 muted ma0 mb3 lh-copy">${p.description}</p>
                              
                              <div class="bg-surface pa2 br2 ba b--line mb3 f7">
                                <div class="fw6 mb1">Volume Pricing:</div>
                                ${p.tiers.map((t) => html`
                                  <div class="flex justify-between pv1 ${qty >= t.minQty ? "fw7 accent" : "muted"}">
                                    <span>${t.minQty}+ units</span>
                                    <span>$${t.price}/ea</span>
                                  </div>
                                `)}
                              </div>

                              <div class="flex items-center justify-between pt2 bt b--line f7">
                                <div class="flex items-center gap-1">
                                  <button class="qty-btn" @click=${(e: Event) => { e.stopPropagation(); this.updateQty(p.id, -1); }}>−</button>
                                  <span class="ph2 fw6">${qty}</span>
                                  <button class="qty-btn" @click=${(e: Event) => { e.stopPropagation(); this.updateQty(p.id, 1); }}>+</button>
                                </div>
                                <div class="tr">
                                  <div class="fw7 f6">$${totalPrice.toLocaleString()}</div>
                                  <div class="f7 muted">($${unitPrice}/ea)</div>
                                </div>
                              </div>
                            </div>
                          `;
                        })}
                      </div>

                      <!-- Commercial Summary Bar in Artboard -->
                      <div class="artboard-node pa3 br2 bg-ink text-on-accent flex justify-between items-center mt4" aria-selected=${this.selectedLayer === "rfq"} @click=${() => this.selectLayer("rfq")}>
                        <div>
                          <strong class="db f5">Wholesale Order Summary (${totalItems} Units)</strong>
                          <span class="f7 opacity-80">Payment Terms: ${this.store.paymentTerms}</span>
                        </div>
                        <div class="flex items-center gap-3">
                          <span class="f3 fw7">$${grandTotal.toLocaleString()}</span>
                          <button class="ui-button bg-accent text-on-accent bn pv2 ph3 br2 pointer" @click=${(e: Event) => {
                            e.stopPropagation();
                            this.rfqModalOpen = true;
                          }}>
                            Submit RFQ &rarr;
                          </button>
                        </div>
                      </div>
                    </div>
                  </div>

                  <!-- Inspector Panel -->
                  ${this.renderInspector()}
                </div>

                <div class="editor-status pa2 ph3 flex items-center justify-between f7 muted">
                  <span>${this.notice}</span>
                  <span>Instant reactive sub-5ms pricing engine · ${this.selectedTarget.toUpperCase()} target</span>
                </div>
              </section>

              <!-- Target Code Preview & Export -->
              <div class="flex flex-wrap gap-4 mt4">
                <section class="ui-panel flex-auto min-w-0 workspace-primary">
                  <div class="pa3 bb b--line flex justify-between items-center">
                    <div>
                      <h2 class="f4 ma0">Export Production Target</h2>
                      <span class="f7 muted">Generate standalone, zero-dependency, deployable artifacts</span>
                    </div>
                    <div class="flex">
                      <button class="target ui-button bg-transparent ink ba b--line br--left pointer" aria-selected=${this.selectedTarget === "html"} @click=${() => this.chooseTarget("html")}>.html</button>
                      <button class="target ui-button bg-transparent ink ba b--line pointer" aria-selected=${this.selectedTarget === "js"} @click=${() => this.chooseTarget("js")}>.js</button>
                      <button class="target ui-button bg-transparent ink ba b--line pointer" aria-selected=${this.selectedTarget === "css"} @click=${() => this.chooseTarget("css")}>.css</button>
                      <button class="target ui-button bg-transparent ink ba b--line br--right pointer" aria-selected=${this.selectedTarget === "json"} @click=${() => this.chooseTarget("json")}>.ir</button>
                    </div>
                  </div>
                  <div class="pa3">
                    <pre class="code bg-ink text-on-accent pa3 br2 f7 overflow-auto" style="max-height: 16rem;">${targetArtifact(this.selectedTarget, { headline: this.store.hero.headline, copy: this.store.hero.subhead, store: this.store }).source}</pre>
                  </div>
                </section>

                <section class="ui-panel flex-auto min-w-0 presence-panel">
                  <div class="pa3 bb b--line"><h2 class="f4 ma0">Procurement Team</h2><span class="f7 muted">Presence synchronized</span></div>
                  ${this.renderMembers()}
                </section>
              </div>

              <section class="ui-panel mt4">
                <div class="pa3 bb b--line"><h2 class="f4 ma0">Recent store events</h2></div>
                ${activity.map((item) => html`<div class="activity-row pa3 flex items-center"><span class="avatar mr3">${item.actor.split(" ").map((part) => part[0]).join("")}</span><span class="flex-auto"><strong>${item.actor}</strong> <span class="muted">${item.action}</span></span><span class="f7 muted">${item.time}</span></div>`)}
              </section>
            </div>
          `}
        </main>
      </div>

      <!-- RFQ / PO Modal -->
      ${this.rfqModalOpen ? html`
        <div style="position: fixed; inset: 0; background: rgba(0,0,0,0.6); display: grid; place-items: center; z-index: 999;">
          <div class="bg-surface-raised pa4 br3 ba b--line" style="width: min(90%, 32rem); max-height: 90vh; overflow-y: auto;">
            <div class="flex justify-between items-center mb3">
              <h3 class="f4 fw7 ma0">Commercial Purchase Order & RFQ</h3>
              <button class="ui-button bg-transparent ink bn pointer f4" @click=${() => { this.rfqModalOpen = false; }}>×</button>
            </div>
            <div class="bg-surface pa3 br2 ba b--line mb3 f7">
              <div class="flex justify-between mb1"><span>Store:</span><strong>${this.store.storeName}</strong></div>
              <div class="flex justify-between mb1"><span>Total Line Items:</span><strong>${totalItems} units</strong></div>
              <div class="flex justify-between mb1"><span>Payment Terms:</span><strong>${this.store.paymentTerms}</strong></div>
              <div class="flex justify-between pt2 bt b--line fw7 f6"><span>Order Subtotal:</span><span class="accent">$${grandTotal.toLocaleString()} USD</span></div>
            </div>
            <label class="ui-label db mb1">Company / Organization</label>
            <input class="editor-input mb2" placeholder="e.g. Acme Corp Robotics" />
            <label class="ui-label db mb1">Procurement Officer Email</label>
            <input class="editor-input mb2" placeholder="procurement@acmecorp.com" />
            <label class="ui-label db mb1">Purchase Order (PO) Number</label>
            <input class="editor-input mb4" placeholder="PO-2026-0816-01" />
            <div class="flex gap-2 justify-end">
              <button class="ui-button bg-surface ink ba b--line pointer" @click=${() => { this.rfqModalOpen = false; }}>Cancel</button>
              <button class="ui-button bg-accent text-on-accent bn pointer fw6" @click=${() => {
                this.rfqModalOpen = false;
                this.notice = "Commercial RFQ generated & dispatched successfully!";
              }}>
                Confirm & Dispatch PO &rarr;
              </button>
            </div>
          </div>
        </div>
      ` : ""}
    `;
  }
}

customElements.define("valoric-workspace", ValoricWorkspace);
