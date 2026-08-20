# Tasks: Levelsio MVP

## Cohesion layer (the hard part)

- [x] T1. `Cohesion.hx` — one state type, four render functions
- [x] T2. `Selection.hx` — one value, enum kind (node | none)
- [x] T3. `Canvas.hx` — renders Rt to DOM, dispatches on click *(realized as `Cohesion.renderCanvas`, one state per D107)*
- [x] T4. `Inspector.hx` — renders selected node's properties *(realized as `Cohesion.renderInspector`)*
- [x] T5. `Layers.hx` — renders tree rows, marks selection *(realized as `Cohesion.renderLayers`)*
- [x] T6. `Code.hx` — renders selected node's IR fragment *(realized as `Cohesion.renderCode`)*

## Vercel deployment

- [x] T7. `vercel.json` — routes, builds, env *(routes point at single `index.js` wrapper — one store)*
- [x] T8. `api/generate.ts` — compile Haxe→JS serverless
- [x] T9. `api/sites.ts` — list creations
- [x] T10. `api/serve.ts` — fold + render a creation
- [x] T11. `public/index.html` — landing page
- [x] T12. `public/generate.html` — the generate client *(= `index.html`, one form)*
- [x] T13. Build script — compile Haxe, copy static, deploy *(now assembles `dist/api/` + compiles Cohesion)*

## Integration

- [ ] T14. Wire golem relay into generate endpoint *(code-complete in `Generate.hx` native branch; UNVERIFIED — needs LLM key)*
- [x] T15. Wire KV store into generate/serve *(JStore on JS target; generate→serve round-trip verified)*
- [ ] T16. Wire edit/lang overlay into serve *(lang is `null` on JS target, no `/api/lang` endpoint — editor edits are in-memory only)*

## Verify

- [x] T17. `verify_deploy.sh` — curl all four endpoints *(13/13 PASS @ localhost:3011)*
- [x] T18. `verify_cohesion.sh` — served page draws, clicks, edits propagate *(12/12 PASS, static-structural)*
