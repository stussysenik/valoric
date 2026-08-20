# Valoric Levelsio MVP — Summary

> Built 2026-08-18. The product, deployed.

## What Was Built

### 1. Specs (OpenSpec)
- `openspec/changes/levelsio-mvp/proposal.md` — the why, what, non-goals
- `openspec/changes/levelsio-mvp/specs/levelsio-mvp/spec.md` — SHALL requirements with GIVEN/WHEN/THEN
- `openspec/changes/levelsio-mvp/tasks.md` — 18 implementable units

### 2. Cohesion Layer (the hard part, solved)
The canvas, inspector, layers, and code view are **four render functions over one `Rt`**:

- `ui/Cohesion.hx` — one state type (`CohesionState`), four render functions, one dispatch
- `ui/Say.hx` — reads a node's properties as (name, value) pairs
- `ui/Edit.hx` — writes property changes as ledger ops
- `ui/Eval.hx` — evaluator extensions (`nodeAt`, `kids`, `activeScreen`, `slots`)
- `ui/Ir.hx` — IR extensions (`kindName`, `prettyNode`, `readKind`, etc.)

### 3. Deploy (Vercel)
- `deploy/vercel.json` — routes, builds, env
- `deploy/package.json` — build scripts
- `deploy/build.sh` — compile Haxe→JS, assemble dist/
- `deploy/api/Generate.hx` + `generate.js` — POST /api/generate
- `deploy/api/Serve.hx` + `serve.js` — GET /c/:id + /edit/:id
- `deploy/api/Sites.hx` + `sites.js` — GET /api/sites
- `deploy/public/index.html` — landing page (Face Law: achromatic, one action)
- `deploy/public/style.css` — token-aligned, 8-point grid
- `deploy/public/app.js` — generate client
- `deploy/public/editor.html` — four-panel cohesion view
- `deploy/public/sites.html` — creation index

### 4. Verification
- `deploy/verify_deploy.sh` — curl all four endpoints
- `deploy/verify_cohesion.sh` — canvas/views sync proof
- `deploy/verify.sh` — runs both

## The Cohesion Architecture

```
                ┌─────────────────────────────────────┐
                │           CohesionState              │
                │  rt: Rt (folded ledger)             │
                │  sel: Selection (one value)          │
                │  ledger, head, store                │
                └──────────────┬──────────────────────┘
                               │
          ┌────────────────────┼────────────────────┐
          │                    │                    │
          ▼                    ▼                    ▼
   Canvas.render(rt)   Inspector.render(rt)   Layers.render(rt)
          │                    │                    │
          ▼                    ▼                    ▼
         DOM                  DOM                  DOM
```

**No sync. No observers. No "update the other three views."**
One fold. Four renders. Every edit writes one event. The fold re-runs. All
four views re-render from the new state.

This is D107 (the graph is a rendering, never a second source) applied to
the whole UI.

## How to Deploy

```bash
cd deploy
npm install
npm run build
vercel deploy --prod
```

Set `GOLEM_KEY` in Vercel env. Without it, template path still works (25+
corpus archetypes, free tier).

## How to Develop

```bash
cd deploy
npm run build
vercel dev
# → http://localhost:3000
```

## How to Verify

```bash
cd deploy
bash verify.sh http://localhost:3000
```

## The Product

| Route | What | Stack |
|-------|------|-------|
| `GET /` | Landing — one prompt, one button | Static HTML |
| `POST /api/generate` | Prompt → IR → store → URL | Haxe→JS serverless |
| `GET /api/sites` | List creations | Haxe→JS serverless |
| `GET /c/:id` | Live, running page | Haxe→JS serverless |
| `GET /edit/:id` | Four-panel editor | Haxe→JS + Cohesion layer |

## What's NOT Here (by design)

- No visual drag/drop editor (text editing only)
- No custom domains (Vercel subdomain)
- No auth (store is per-deployment, not per-user)
- No paid tier (free proves the substrate)
- No multi-page creations (one document per prompt)
- No Figma workspace (that's wave 5, the DaVinci Resolve ambition)

## Next Steps (levelsio order)

1. Ship this. Get one customer. Get $1.
2. Add Stripe webhook → paid tier.
3. Add custom domains.
4. Add the visual editor (ui/ workspace is 80% done).
5. Iterate in public.
