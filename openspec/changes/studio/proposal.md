# Proposal: studio — many projects, each alive, generation that survives

> **Language: Haxe 4.3.x — D1 agreed. Depends on: ledger (built, gate-green),
> kernel (built, gate-green), golem (proposal), editor (D25 agreed).**
> Proposal only; no spec, no code until the user approves. Its spec waits on the
> positioning-interfaces scholar pass (D28 item 2) — writing it now would rest
> on confident vibes, which the working agreement forbids.

## Why

D28 (user, 2026-07-27) names an organ the corpus does not have. Every existing
change operates on **one document**: `canvas` renders it, `editor` edits it,
`golem` proposes bytes into it, `ship` deploys it. Nothing owns *many projects*,
nothing owns generation that spans more than one call, and nothing owns the
user's code on disk.

The gap in the user's own words:

- "each project needs a visual preview"
- "at any time you could like generate and expand the idea"
- "more deterministic behavior so that you can change one line but also larger
  codes of blocks"
- "we'll have to have infrastructure and all the user data"
- "let's just do it for one user for us locally but means we'll have to have
  access to code to each of the project"

## The load-bearing finding

**Durable execution is a ledger projection, not a new engine.**

The user asks for "things like effect/temporal but in haxe". Temporal's
mechanism is an append-only history of completed steps plus deterministic
replay: on resume, the engine re-runs the workflow and serves recorded results
for steps already done, so only the unfinished tail executes. The ledger already
*is* an append-only, hash-chained, canonically-serialized event log with a
version DAG — the substrate durable execution is built on, already gate-green
and already the fidelity contract (`ledger format > IR schema > kernel >
projections`).

So `studio` does not import an effect system and does not re-derive Temporal. It
adds **one event family** to the ledger (step proposed / step accepted / step
refused) and **one replay rule**: a generation that dies mid-flight resumes by
reading its own trail. Estimated cost falls from an engine to a registry entry
plus a fold — consistent with the decade law that growth lives in registries
(0.8; the estimate is the claim most likely to be wrong and is the first thing
the spec must test).

This also answers item 6 without new machinery. "Change one line" and "change
larger blocks" are the **same operation at two scopes**: a proposal is bytes over
a span, and the span is a parameter. One line is a span of one; a block is a
span of many. Both face the identical two gates — shape, then graph — so both
are deterministic in the only sense that matters: the grammar decides, and an
invalid result is refused rather than shipped. This is why v0's class of tool
"leans too much into probability" (item 7): a zod-shaped schema constrains the
*shape* of what a model emits, but nothing downstream decides whether it
*means* anything in the document it lands in. Valoric already has that judge.

## What changes

Four capabilities, sequenced. Each is a separate spec; this proposal is the map.

1. **`project` — the store.** Many projects under one local root, each owning
   its ledger, its IR document, and a path to real code on disk. Single user,
   local, no server (D28 item 9). The revenue seam is designed in, not
   retrofitted: a project is already the unit `ship` deploys and the unit sync
   would replicate, so the multi-project shape must exist before `ship`
   hardens, or `ship` gets rewritten. **This is the sequencing risk in the
   corpus** — `ship` is currently specced against a single implicit document.
2. **`preview` — every project alive.** Per-project running preview, always
   available (item 4). Mechanically this is `canvas`'s retained scene graph
   instantiated per project rather than once globally, plus the device frames
   `workspace` 3.2/3.3 already built. Mostly composition of shipped parts.
3. **`step` — durable generation.** The ledger event family and replay rule
   above. Drives "generate and expand at any point" (item 5) as a resumable
   trail rather than one call that either returns or is lost. `golem` supplies
   the provider; `step` supplies the loop that survives a crash, a refusal, or
   a machine move.
4. **`span` — determinism at two grains.** The scope parameter on a proposal
   (item 6). Belongs as an amendment to `golem`'s spec, not a change of its
   own, once `golem`'s spec exists.

## What this does NOT change

- **The kernel.** No new constructor, no widened algebra. A generated step
  returns bytes and faces the existing gates.
- **`editor`.** Direct manipulation stays exactly as D25 specced it. `studio`
  is the layer above one document, never inside it.
- **The ≤8k kernel law.** Every item above is registry-shaped or a fold over
  existing events.

## Open questions

1. **Code access scope.** "Access to code to each of the project" — read for
   context only, or write? Write means Valoric edits files it did not author,
   which is Onlook's substrate and was explicitly *not* adopted (D24: reference
   face, never architecture). Recommend read-first, and treat write as its own
   gated decision (0.75). **User decides.**
2. **Preview cost.** N live previews is N scene graphs; the frame budget is
   specced for one. Needs a measured ceiling before the spec claims "always
   available".
3. **Positioning interfaces (D28 item 2).** Unstudied. Blocks the `project` and
   `preview` specs, not this proposal.
4. **LVGL as artboard backend** (user, 2026-07-27). LVGL v9 marks dirty areas,
   builds a draw-task list, dispatches to swappable draw units, and flushes a
   buffer — the Face Law frame loop and D7's renderer-agnostic law, derived
   independently by an embedded-graphics project. Desktop hosting is real
   (SDL/Wayland/DRM/GLFW, all EGL-capable). The cost is exact: C99, so it
   reopens D1's no-FFI seam — clean through hxcpp on native, WASM on web — and
   its widget set is embedded-HMI class, not Figma-class chrome. Recommend it
   be evaluated for the **artboard backend slot only**, never the chrome
   (0.7). Its strongest immediate value is as a *reference*: the pipeline is
   proof the retained-scene-plus-swappable-backend law is sound. **User
   decides.**

## Register

The shell should **feel a little like VSCode** (user, 2026-07-27) — which is D3
restated, and consistent with D24: VS Code's *layout patterns* are studied and
re-derived, its core never forked. The infrastructure reference is v0's shape —
per-project generation, preview and hosting — with its probabilistic core
replaced by the grammar, per the finding above.

## Gates

- `openspec validate studio --strict` **passes** as of 2026-07-31: the first
  spec landed as `specs/project-store/spec.md`, the sync-owned half of items 1
  and 3. Items 2 (`preview`) and 4 (`span`) remain unspecced and are argued out
  of that spec by name rather than dropped.
- `sync/verify_ship.sh` is the gate for the specced half. It is **extended**,
  never replaced — `ship`'s 25 PASS legs and its seven `NOT PROVEN:` lines
  stand unchanged, and `studio` closes none of them.

## Correction 2026-07-31 — the load-bearing finding was half wrong, in the cheap direction

The finding above estimated "one event family (step proposed / accepted /
refused) plus one replay rule". Reading `kernel/events/Event.hx` before writing
the type: the algebra **already** carries `Writer.Golem` with `EventKind.Accept`
and `EventKind.Reject`, and `kernel/tests/TestGolem.hx:185` already constructs
one. The family exists; adding a second would put a kernel type beside the thing
that wanted it (D108) and make two representations of one fact. **Only the
replay rule was missing, and a replay rule is a fold.** The estimate was named
in the proposal as the claim most likely to be wrong. It was.
