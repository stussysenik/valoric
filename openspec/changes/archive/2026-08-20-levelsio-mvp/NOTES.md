# NOTES: Levelsio MVP — Sellable Minimalist Version

> 2026-08-19T08:15 — generation-composition unit landed. Loop is alive, personalized, deploy-ready.

## Unix-philosophy build principle (user directive)

Build it like `jq`/`ripgrep`/`fzf`: **each piece does one thing well, composes, no monolith.**
The product is a pipeline of single-purpose stages, not a blob:

```
prompt ─► pickTemplate ─► loadArchetype ─► PERSONALIZE ─► seed ─► store ─► SERVE(+build-up)
          (keyword map)    (one of 5)      (name swap)         (fold)  (KV)    (animated render)
```

Each stage is independently testable, replaceable, ~10-30 LOC. The free tier is the
composition of the first five — zero COGS, no LLM. Paid tiers swap in an LLM stage later.

## What this session did

1. **Fixed the broken deploy assembly** — `vercel.json` pointed at 3 non-existent `.js`
   files; `build.sh` never copied api functions into `dist/api/`. Both fixed. `dist/` is
   now complete and reproducible.
2. **Personalization** (`Generate.personalize`) — the conversion unlock. Free tier now
   serves the user's *actual business name* everywhere (headline + body), not "Acme".
   11/11 focused tests, red-first (caught a description-as-name bug, fixed it).
3. **Generation build-up** (`Site.hx`) — sections stream in on a 150ms stagger
   (`valoric-section-in` keyframe + bootstrap JS). Kills the "dummy / nothing generating"
   feeling. Code-verified in served HTML.
4. **Landing copy** — B2B value prop ("Your business, online."), removed the API-key
   jargon that killed conversions.
5. **Wrote the sellable-version spec** (`specs/levelsio-mvp-v2/`) — refined direction
   after grilling: agencies/freelancers ($30-100/seat), drag-and-drop is #1.

**Evidence:** `verify_deploy.sh` 13/13 · `verify_cohesion.sh` 12/12 · all 5 archetypes
personalize · prompt→name→serve flow live (headline "Noodle Nirvana", 0 placeholders).

## State

| Spec task | Status | Evidence |
|-----------|--------|----------|
| T2 build-up | **done** | `Site.hx` keyframe + stagger JS, verified in HTML |
| T5 landing | **done** | index.html B2B copy, no jargon |
| T4 drag-and-drop | **done** | `Ir.reorderKids` + `Web.reorder`; `TestIr.reorder` red-first; runtime in served page |
| T1 vertical templates | open | restaurant/shop/blog/portfolio already concrete; landing is generic |
| T3 inline text edit | open | makes it a *tool* |
| T6 verify | open | `verify_sellable.sh` |

Original `levelsio-mvp` tasks: 16/18 (T14 golem relay unverified, T16 lang overlay null on JS).

## T4 — how it works (2026-08-20)

Drag-and-drop section reorder is live on the served page. The chain:

```
pointerdown on handle → startDrag (record natural top + pointer offset)
pointermove → onDragMove (translateY by stable origin, clamp, track dropIndex)
pointerup → onDragUp → Web.reorder(id, to)
              → Ir.reorderKids(root.kids, id, to)   [pure, Ir.hx]
              → rt.app = Ir.withRoot(rt.app, ...)   [update document]
              → reorderDom(moved)                  [re-sequence #page>div]
```

**Honest limits (NOT PROVEN):** the served runtime carries no Ledger, so the reorder
is in-memory — the same seam `press`/`edit` use. "Persists to ledger / undo restores"
is spec text the implementation does NOT yet meet; that needs a client-side ledger
(stack: `ui/Hist` ported to the runtime) and is the next increment. What IS proven:
the section follows the hand, drops on a sibling midline, others reflow, and the
resulting document parses back in order (`TestIr.reorder`, red-first).

## Next unit (recommended): inline text edit (T3) — makes it a *tool*

T4 proved the pointer/reorder seam. T3 reuses it minimally: click a text node on the
served page, type, the text updates on screen and writes one runtime edit. It's the
simplest edit that turns a generated page from a brochure into an instrument — and it
exercises the edit half of the same `Web` surface T4 exercised the drag half of.

**Before that, get it on a real URL** (DEVICE gate — needs your Vercel auth):

```bash
cd deploy && vercel deploy --prod
```

The build is deploy-ready: `bash build.sh` produces a complete `deploy/dist/`. Set
`GOLEM_KEY` in Vercel env for the LLM path; without it, the free template path works.
Then open a `/c/<id>` and **drag a section** — the handle shows on hover. That's the
T4 face; review it before T3.

## How to run it now

```bash
cd deploy
bash build.sh            # compile Haxe → JS, assemble deploy/dist
node test_server.js      # local server on :3011  (or: vercel dev)
bash verify_deploy.sh http://localhost:3011     # 13/13
bash verify_cohesion.sh http://localhost:3011   # 12/12
```

`test_server.js` is a throwaway harness (raw-node `http` + a Vercel-shaped `res`
adapter) — delete it once `vercel dev` replaces it.
