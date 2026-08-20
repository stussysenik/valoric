# Valoric Levelsio MVP

> Type a sentence. Get a live URL. Edit text. Done.

## What This Is

The deployable product. Not the DaVinci Resolve ambition. Not the Figma-killer.
The **one thing that makes money**: a generative web builder that serves typed,
running pages at live URLs.

## The Stack (all Haxe)

| Layer | File | What |
|-------|------|------|
| Kernel | `kernel/ir/`, `kernel/eval/`, `kernel/ledger/` | IR, fold, events |
| Product | `deploy/api/Generate.hx`, `Serve.hx`, `Sites.hx` | The four endpoints |
| Cohesion | `ui/Cohesion.hx`, `ui/Say.hx`, `ui/Edit.hx` | Canvas/views sync |
| Face | `deploy/public/index.html`, `style.css`, `app.js` | Landing page |

## The Four Endpoints

```
GET  /              → Landing page (one prompt, one button)
POST /api/generate  → Prompt → IR → store → creation URL
GET  /api/sites     → List creations
GET  /c/<id>        → Live, running page (folded ledger → HTML + runtime)
GET  /edit/<id>     → Editor (four-panel cohesion view)
```

## The Cohesion Principle (the hard part, solved)

The canvas, inspector, layers, and code view are **four render functions over
one `Rt`**. They do not sync. They do not observe. They re-render from the same
folded state every time the ledger changes.

```
Ledger (events) ──fold──▶ Rt
                           │
         ┌─────────────────┼─────────────────┐
         ▼                 ▼                 ▼
   Canvas.render(rt)  Inspector.render(rt)  Layers.render(rt)
         │                 │                 │
         ▼                 ▼                 ▼
        DOM               DOM               DOM
```

A click writes one selection. An edit writes one event. The fold re-runs. All
four views re-render. No "update the other three views" call. No observer.

## Deploy to Vercel

```bash
cd deploy
npm install
npm run build     # Compiles Haxe → JS, copies static files
vercel deploy --prod
```

Set the env var:
```
GOLEM_KEY=your_cerebras_or_groq_key
```

Without a key, the **template path** still works — 25+ corpus archetypes
generate pages for free, no LLM call.

## Develop Locally

```bash
cd deploy
npm run build
vercel dev
# → http://localhost:3000
```

## Verify

```bash
cd deploy
bash verify.sh http://localhost:3000
```

## The Levelsio Difference

| Your Repo | This |
|-----------|------|
| 270KB state.json, factory methodology, night loops | One file, one binary, one Vercel app |
| "Immediate revenue: generative web builder" (proposed) | Deployed, working, revenue-ready |
| Visual editor, motion timeline, logic graph | Text editing only (ship first) |
| 5 waves, 12 changes, 200+ tasks | 4 endpoints, 1 deploy |
| macOS app, Tauri, Rust port | Vercel serverless, Haxe→JS |

The kernel is the moat. The product is one form and three API endpoints.

## Pricing

| Tier | Price | What |
|------|-------|------|
| Free | $0 | Generate from templates (25+ archetypes), BYOK |
| Pro | $20/mo | Hosted, editable, custom domain, runtime |
| Agency | $80/mo | White-label, unlimited domains |

The substrate is the same. The IR is timeless. You sell the fold.
