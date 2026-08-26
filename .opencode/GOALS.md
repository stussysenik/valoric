# Long-Horizon Goals

One active goal at a time. The ACTIVE section is re-injected into every
opencode request (plugin: goals.js), so it survives compaction and new
sessions. Manage with /goal-set, /goal-check, /goal-done, /goal-show.

## ACTIVE
- **goal**: Ship Valoric's generative algorithm as a launched product — Penpot/Onlook/Origami-grade document pipeline transpiled onto a Zed-style game-driven canvas engine, deployed as a managed SaaS with a live landing page.
- **success criteria**:
  - [ ] All existing platform gates green on a clean tree: `./verify.sh` exits 0
  - [ ] Prior-art study exists naming one concrete adopted mechanism each from penpot, onlook, origami, and zed: `DOCS/PRIOR-ART-CANVAS.md` exists with those four headings
  - [ ] Game-driven architecture decision recorded: `DOCS/DECISIONS.md` contains an entry adopting a fixed-timestep render/update loop for the canvas engine
  - [ ] Canvas engine hits its frame budget: the studio corpus renders at ≤ 16 ms/frame in the profiling bench (`react-profiler-analyze` or `native-profiler-analyze` reports no commits ≥ 16 ms)
  - [ ] Penpot document path works end-to-end: a Penpot-exported document converts to Valoric IR and folds grammar-clean — converter test in the verify corpus exits 0
  - [ ] Landing page deployed: production URL returns HTTP 200 with the product hero copy
  - [ ] Managed SaaS live end-to-end: signup → workspace → generate-from-prompt succeeds against production (HTTP 2xx at every hop)
  - [ ] Billing wired: Stripe checkout session can be created from production (HTTP 2xx)
- **started**: 2026-08-26
- **next action**: Make `./verify.sh` exit 0 — baseline run 2026-08-26 is red on: layering ("a ledger writer outside Store.hx"), Mac bundle build-from-scratch, body-lint derived-regions drift + orphaned records + stale demos. Repair gates one at a time, re-running `./verify.sh` after each; criterion 1 closes only at exit 0. Then proceed to the Penpot import converter (criterion 5).

## LOG
- 2026-08-26: Goal set. Prior-art study written (`DOCS/PRIOR-ART-CANVAS.md`: penpot/onlook/origami/zed, mechanisms cited to source); D142 recorded (fixed-timestep update tick + invalidated paint); `ralph.sh` goal loop installed. Baseline `./verify.sh` found RED (layering writer, mac bundle, body-lint drift/orphans/stale demos) — criterion 1 stays open; next action points the ralph loop at it.
