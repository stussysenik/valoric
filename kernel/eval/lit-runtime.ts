import { LitElement, html, css, nothing } from 'lit';
import { customElement, property, state } from 'lit/decorators.js';

// --- IR types (mirror kernel/ir/Ir.hx) -----------------------------------

type Ty = 'str' | 'int' | 'bool';

interface Cell {
  id: string;
  init: any;
  ty: Ty;
  from?: { fn: string; src: string } | null;
}

interface Edge {
  dst: string;
  fn: string;
  slot: string;
  src: string;
}

type NodeKind =
  | { k: 'stack'; id: string; dir: string; gap: string; kids: IRNode[]; style?: any }
  | { k: 'text'; id: string; content: string; style?: any }
  | { k: 'button'; id: string; label: string; act: any; style?: any }
  | { k: 'input'; id: string; cell: string; placeholder: string; style?: any }
  | { k: 'grid'; id: string; cols: any; gap: string; kids: IRNode[]; style?: any }
  | { k: 'each'; id: string; src: string; kids: IRNode[]; style?: any }
  | { k: 'screen'; id: string; at: string; kids: ScreenKid[]; style?: any }
  | { k: 'img'; id: string; src: string; alt: string; style?: any }
  | { k: 'checkout'; id: string; label: string; list: string; style?: any };

interface IRNode {
  id: string;
  k: string;
  content?: string;
  label?: string;
  act?: any;
  cell?: string;
  placeholder?: string;
  dir?: string;
  gap?: string;
  kids?: IRNode[];
  cols?: any;
  src?: string;
  at?: string;
  alt?: string;
  list?: string;
  style?: any;
  pos?: string;
}

interface ScreenKid {
  name: string;
  id: string;
  k: string;
  kids?: IRNode[];
  [key: string]: any;
}

interface IRDoc {
  cells: Cell[];
  edges: Edge[];
  root: IRNode;
  v: number;
}

// --- Tachyons class mapping (mirror kernel/emit/skins/Tachyons.hx) ------

const RANK_NAME: Record<string, string> = {
  'micro': 'micro', 'inline': 'inline', 'within-group': 'within',
  'group': 'group', 'between': 'between', 'sections': 'sections',
  'page': 'page',
};

const PAD_CLASS: Record<string, string> = {
  'micro': 'pa1', 'inline': 'pa2', 'within-group': 'pa3',
  'group': 'pa4', 'between': 'pa5', 'sections': 'pa6', 'page': 'pa7',
};

const BORDER_CLASS: Record<string, string> = {
  'hair': 'ba bw1', 'thin': 'ba bw2', 'thick': 'ba bw3',
};

const RADIUS_CLASS: Record<string, string> = {
  's': 'br1', 'm': 'br2', 'l': 'br3', 'full': 'br-100',
};

const SHADOW_CLASS: Record<string, string> = {
  'soft': 'shadow-1', 'mid': 'shadow-2', 'deep': 'shadow-3', 'hard': 'shadow-4',
};

const MEASURE_CLASS: Record<string, string> = {
  'narrow': 'mw5', 'text': 'mw7', 'wide': 'mw8', 'full': 'mw-100',
};

const ALIGN_CLASS: Record<string, string> = {
  'start': 'tl', 'center': 'tc', 'end': 'tr',
};

const WEIGHT_CLASS: Record<string, string> = {
  'light': 'fw3', 'book': 'fw4', 'medium': 'fw5', 'bold': 'fw7', 'black': 'fw9',
};

const STEP_CLASS: Record<string, string> = {
  'mono-m2': 'f7', 'mono-m1': 'f6', 'mono-0': 'f5',
  'm2': 'f7', 'm1': 'f6', '0': 'f5', '1': 'f4', '2': 'f3', '3': 'f2', '4': 'f1',
};

function colorClass(p: any): string {
  if (typeof p === 'string') return p;
  if (p.role) {
    const map: Record<string, string> = {
      'surface-desk': 'white', 'text-primary': 'near-black',
      'grammar': 'dark-gray', 'grammar-soft': 'mid-gray',
      'golem': 'blue', 'golem-soft': 'light-blue',
      'alive': 'green', 'alive-soft': 'light-green',
      'refusal': 'red', 'refusal-soft': 'light-red',
    };
    return map[p.role] || 'near-black';
  }
  if (p.ink) return p.ink;
  if (p.paper) return p.paper;
  if (p.blue) return p.blue;
  if (p.amber) return p.amber;
  if (p.green) return p.green;
  if (p.red) return p.red;
  return 'near-black';
}

function paintClasses(p: any): string {
  if (!p) return '';
  return ' ' + colorClass(p);
}

function styleClasses(st: any): string {
  if (!st) return '';
  let cls = '';
  if (st.bg) cls += ' bg-' + colorClass(st.bg);
  if (st.fg) cls += ' ' + colorClass(st.fg);
  if (st.border) cls += ' ' + BORDER_CLASS[st.border.w] + ' b--' + colorClass(st.border.p);
  if (st.shadow) cls += ' ' + SHADOW_CLASS[st.shadow];
  if (st.pad) cls += ' ' + PAD_CLASS[st.pad] || 'pa3';
  if (st.radius) cls += ' ' + RADIUS_CLASS[st.radius];
  if (st.weight) cls += ' ' + WEIGHT_CLASS[st.weight];
  if (st.family) {
    const fmap: Record<string, string> = { 'sans': 'sans-serif', 'serif': 'serif', 'mono': 'monospace' };
    cls += ' ' + (fmap[st.family] || 'sans-serif');
  }
  if (st.step) cls += ' ' + STEP_CLASS[st.step] || '';
  if (st.measure) cls += ' ' + MEASURE_CLASS[st.measure];
  if (st.align) cls += ' ' + ALIGN_CLASS[st.align];
  return cls;
}

// --- Evaluator ---------------------------------------------------------

interface Rt {
  app: IRDoc;
  cells: Map<string, any>;
  slots: Map<string, string>;
}

function buildRt(doc: IRDoc): Rt {
  const cells = new Map<string, any>();
  for (const c of doc.cells) {
    cells.set(c.id, c.init);
  }
  const rt: Rt = { app: doc, cells, slots: new Map() };
  resolveEdges(rt);
  return rt;
}

function resolveEdges(rt: Rt) {
  for (const edge of rt.app.edges) {
    const val = rt.cells.get(edge.src);
    const resolved = applyFn(val, edge.fn);
    rt.slots.set(edge.dst + ':' + edge.slot, String(resolved));
  }
}

function applyFn(val: any, fn: string): string {
  if (fn === 'show-int') return String(Math.trunc(Number(val) || 0));
  if (fn === 'show-float') return String(Number(val) || 0);
  if (fn === 'show-bool') return val ? 'true' : 'false';
  return String(val ?? '');
}

function cellVal(rt: Rt, cellId: string): any {
  return rt.cells.get(cellId);
}

function fieldSlot(rt: Rt, nodeId: string, slot: string): string | null {
  return rt.slots.get(nodeId + ':' + slot) ?? null;
}

function press(rt: Rt, id: string): { ok: true; rt: Rt } | { ok: false; refusal: string } | { checkout: true; list: string } {
  const node = findNode(rt.app.root, id);
  if (!node || !node.act) return { ok: false, refusal: 'no action' };
  return applyAction(rt, node.act);
}

function findNode(root: IRNode, id: string): IRNode | null {
  if (root.id === id) return root;
  if (root.kids) {
    for (const kid of root.kids) {
      const found = findNode(kid, id);
      if (found) return found;
    }
  }
  return null;
}

function applyAction(rt: Rt, act: any): { ok: true; rt: Rt } | { ok: false; refusal: string } {
  const cells = new Map(rt.cells);
  const kind = act.a;

  if (kind === 'incr') {
    const cur = Number(cells.get(act.cell) || 0);
    cells.set(act.cell, cur + 1);
  } else if (kind === 'set') {
    cells.set(act.cell, act.to);
  } else if (kind === 'toggle') {
    const cur = cells.get(act.cell);
    cells.set(act.cell, !cur);
  } else if (kind === 'append') {
    const list: any[] = [...(cells.get(act.list) || [])];
    const row: any = { key: String(Date.now()) };
    for (const f of act.fields || []) row[f.name] = f.value;
    list.push(row);
    cells.set(act.list, list);
    if (act.seq) cells.set(act.seq, (cells.get(act.seq) || 0) + 1);
    for (const r of act.resets || []) cells.set(r.name, r.value);
  } else if (kind === 'drop') {
    const list: any[] = (cells.get(act.list) || []).filter((r: any) => r.key !== act.key);
    cells.set(act.list, list);
  } else if (kind === 'patch') {
    // simplified: set a field on a record in a list
    const list: any[] = [...(cells.get(act.list) || [])];
    const item = list.find((r: any) => r.key === act.key);
    if (item) item[act.field] = act.to;
    cells.set(act.list, list);
  } else if (kind === 'nav') {
    cells.set(act.cell, act.to);
  } else {
    return { ok: false, refusal: 'unknown action: ' + kind };
  }

  const newRt: Rt = { ...rt, cells, slots: new Map() };
  resolveEdges(newRt);
  return { ok: true, rt: newRt };
}

function edit(rt: Rt, id: string, text: string): { ok: true; rt: Rt } | { ok: false; refusal: string } {
  const node = findNode(rt.app.root, id);
  if (!node || !node.cell) return { ok: false, refusal: 'no cell' };
  const cells = new Map(rt.cells);
  const ty = rt.app.cells.find(c => c.id === node.cell)?.ty;
  cells.set(node.cell, ty === 'int' ? parseInt(text) || 0 : text);
  const newRt: Rt = { ...rt, cells, slots: new Map() };
  resolveEdges(newRt);
  return { ok: true, rt: newRt };
}

// --- Lit component -----------------------------------------------------

@customElement('valoric-app')
class ValoricApp extends LitElement {
  @property({ type: String }) doc = '';
  @state() private rt: Rt | null = null;

  static styles = css`
    :host { display: block; }
    button { cursor: pointer; }
    button:active { opacity: 0.8; }
    img { display: block; width: 100%; height: auto; }
  `;

  connectedCallback() {
    super.connectedCallback();
    if (this.doc) {
      try {
        const parsed = JSON.parse(this.doc);
        this.rt = buildRt(parsed);
      } catch (e) {
        console.error('valoric: failed to parse doc', e);
      }
    }
  }

  private handleClick(e: MouseEvent, id: string) {
    if (!this.rt) return;
    e.preventDefault();
    const result = press(this.rt, id);
    if ('ok' in result && result.ok) {
      this.rt = result.rt;
      this.requestUpdate();
    } else if ('checkout' in result) {
      this.checkout(result.list);
    } else if ('ok' in result && !result.ok) {
      const status = document.getElementById('valoric-status');
      if (status) { status.style.display = 'block'; status.textContent = result.refusal; }
    }
  }

  private handleInput(e: Event, id: string) {
    if (!this.rt) return;
    const target = e.target as HTMLInputElement;
    const result = edit(this.rt, id, target.value);
    if ('ok' in result && result.ok) {
      this.rt = result.rt;
      this.requestUpdate();
    }
  }

  private checkout(listId: string) {
    if (!this.rt) return;
    const rows = this.rt.cells.get(listId) || [];
    fetch('/v0/checkout', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(rows),
    }).then(r => r.json()).then(d => { if (d.url) window.location.href = d.url; });
  }

  private esc(s: string): string {
    return String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  }

  private renderNode(node: IRNode, item?: any): any {
    if (!this.rt) return nothing;
    const st = styleClasses(node.style);

    switch (node.k) {
      case 'stack': {
        const d = node.dir === 'h' ? 'row flex-wrap:wrap' : 'column';
        const gap = RANK_NAME[node.gap] || 'within';
        const layout = `display:flex;flex-direction:${d};gap:var(--space-${gap})`;
        return html`<div id="${node.id}" class="${st.trim()}" style="${layout}">${node.kids?.map(k => this.renderNode(k, item))}</div>`;
      }
      case 'grid': {
        const cols = node.cols?.count || 2;
        const gap = RANK_NAME[node.gap] || 'within';
        const layout = `display:grid;grid-template-columns:repeat(${cols},minmax(0,1fr));gap:var(--space-${gap})`;
        return html`<div id="${node.id}" class="${st.trim()}" style="${layout}">${node.kids?.map(k => this.renderNode(k, item))}</div>`;
      }
      case 'text': {
        const bound = fieldSlot(this.rt, node.id, 'text');
        const text = bound ?? node.content ?? '';
        return html`<span id="${node.id}" class="${st.trim()}">${this.esc(text)}</span>`;
      }
      case 'button': {
        const bound = fieldSlot(this.rt, node.id, 'label');
        const label = bound ?? node.label ?? '';
        return html`<button id="${node.id}" type="button" class="${st.trim()}" @click="${(e: MouseEvent) => this.handleClick(e, node.id)}">${this.esc(label)}</button>`;
      }
      case 'input': {
        const val = cellVal(this.rt, node.cell);
        const display = val != null ? String(val) : '';
        return html`<input id="${node.id}" class="${st.trim()}" placeholder="${this.esc(node.placeholder)}" .value="${display}" @input="${(e: Event) => this.handleInput(e, node.id)}" @keydown="${(e: KeyboardEvent) => { if (e.key === 'Enter') this.handleInput(e, node.id); }}">`;
      }
      case 'img': {
        return html`<img id="${node.id}" class="${st.trim()}" src="${this.esc(node.src)}" alt="${this.esc(node.alt || '')}">`;
      }
      case 'each': {
        const items: any[] = cellVal(this.rt, node.src) || [];
        return html`<div id="${node.id}" class="${st.trim()}">${items.map(row => html`<div>${node.kids?.map(k => this.renderNode(k, row))}</div>`)}</div>`;
      }
      case 'screen': {
        const at = cellVal(this.rt, node.at);
        const active = node.kids?.find((s: any) => s.name === at) || node.kids?.[0];
        if (!active) return html`<div id="${node.id}"></div>`;
        return html`<div id="${node.id}" class="${st.trim()}">${active.kids?.map((k: IRNode) => this.renderNode(k))}</div>`;
      }
      case 'checkout': {
        return html`<button id="${node.id}" type="button" class="${st.trim()}" @click="${() => this.checkout(node.list)}">${this.esc(node.label || 'Checkout')}</button>`;
      }
      default:
        return html`<div id="${node.id}"></div>`;
    }
  }

  render() {
    if (!this.rt) return html`<div>Loading...</div>`;
    return this.renderNode(this.rt.app.root);
  }
}

// --- Bootstrap API (matches Site.hx expectations) ----------------------

interface Window {
  V: {
    init: (docJson: string) => void;
    press: (id: string) => void;
    edit: (id: string, text: string) => void;
    checkout: (listId: string) => void;
  };
}

let appInstance: ValoricApp | null = null;

function init(docJson: string) {
  let el = document.querySelector('valoric-app') as ValoricApp | null;
  if (!el) {
    el = document.createElement('valoric-app') as ValoricApp;
    document.body.appendChild(el);
  }
  el.doc = docJson;
  appInstance = el;
}

function pressHandler(id: string) { appInstance?.handleClick(new MouseEvent('click'), id); }
function editHandler(id: string, text: string) { appInstance?.handleInput({ target: { value: text } } as any, id); }
function checkoutHandler(listId: string) { appInstance?.checkout(listId); }

(window as any).V = { init, press: pressHandler, edit: editHandler, checkout: checkoutHandler };
