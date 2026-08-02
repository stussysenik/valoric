# NOTES: justify

## Status

**Spec written 2026-08-02 (teacher session). Zero implementation.** Tasks 1–10
are open. The next session implements task 1 and works forward; every task
carries its own test and the gate is `kernel/verify_ircore.sh` until task 9.

## Evidence the spec rests on — read at the line, not inferred

Every claim below was verified in this tree on 2026-08-02. A future session
should not re-derive them.

| claim | where | reading |
|---|---|---|
| a stack emits only direction and gap | `kernel/emit/targets/Html.hx:215` | `flex()` returns `display:flex;flex-direction:row\|column;gap:var(--space-N)` and nothing else |
| `justify-content` does not exist | `grep -rIw justify kernel ui --include='*.hx'` | **0** hits |
| `flex-grow` does not exist | `grep -rIw grow kernel ui --include='*.hx'` | **0** hits |
| cross-axis alignment **does** exist | `kernel/scale/Scale.hx:547–551` | `s.align` emits `align-items:<flex-start\|center\|flex-end>` **and** `text-align:<name>` in one branch |
| the grid is equal columns only | `kernel/ir/Ir.hx:16` | `enum Cols { C2; C3; C4; C6; }` — no span, no fraction |
| the style-row registry is one list | `kernel/scale/Scale.hx:~460` | `rows` entries are `{name, opts, get, set}`; the inspector reads this and nothing else |
| four targets share the paint seam | `grep -ln "paint(" kernel/emit/targets/*.hx` | `React`, `Svelte`, `Html`, `Vue`; `Next` goes through React, `Web` through HTML |
| the canvas does not lay out twice | `ui/Project.hx:593` | comment: *"a second layout of a scene the projection already laid out"* — the artboard reads the projection's boxes, so an `Html.hx` emission reaches the editor for free |

**The correction that shaped the design.** The first reading of this session
claimed `Style.align` was text-align masquerading as box alignment. It is not —
it emits both `align-items` and `text-align`. Cross-axis alignment already works.
That is why the spec adds a `text` **override** rather than splitting `align`:
the override keeps every committed golden byte-identical and `parity.txt`
additive, which a split would not.

## Open questions

- **Q1 — is `justify` legal on `NGrid`?** Spec says **no** and gate 2 refuses it.
  A grid's columns are equal by construction so there is no main-axis remainder,
  and `justify-content` means something different on a CSS grid. Reopening this
  needs the grid's own semantics written first. *Holder: teacher. Closes on: a
  decision, only if an archetype demands it.*
- **Q2 — should `grow` be an integer weight?** Spec chooses `Bool`. Widening to a
  closed weight enum later is additive. *Holder: teacher. Closes on: an archetype
  that splits a remainder unevenly.*

## Filed elsewhere — found this session, not part of this change

- **`NEach` has a hardcoded axis.** `kernel/emit/targets/Html.hx:123` emits an
  each as `flex(DV, Within)` — always vertical, always the `Within` gap. A list
  of cards in a row is therefore inexpressible for the same reason a nav was.
  Named as an explicit non-goal in the proposal so a student session does not
  reach for it; it wants its own small change once `justify` has landed.
- **The Motion page is inert for 24 of ~25 corpus documents.** `Shell.hasClock`
  (`ui/Shell.hx:508`, set at `:906` from `rt.app.clock != null`) gates the `Play`
  control, the frame loop and the page's whole behaviour. Exactly one corpus
  document — `kernel/corpus/clock.json` — carries a clock. This is not a bug in
  the gate; it is that nothing else has a clock to play. Owner reported the
  Motion tab as "not working" on 2026-08-02 and this is the mechanism. **Logic
  was reported the same way and has NOT been diagnosed** — that is open.
- **The top bar has no zones.** `Shell.toolbar()` (`ui/Shell.hx:617`) is a flat
  `Array<String>` pushed in order — Device, Zoom Out, Zoom, Zoom In, Fit, Rulers,
  Insert, Golem, the panes, Publish — so document identity, viewport state, tools
  and panel toggles all render at equal weight in one row. `Publish` is drawn
  twice (top-right and bottom-right) in the 2026-08-02 screenshot.

## Reference pins added this session

`reference/PINS.json` gained four entries, all fetched and verified non-empty
via `haxe -cp tasks --run Pin`:

| pin | sha | why it was pinned |
|---|---|---|
| `tldraw` | `4c6a5fb` | `packages/tldraw/src/lib/ui` (141 files) — a style panel that renders only the properties the selection carries, which is the answer to an inspector showing eighteen em-dashes |
| `penpot` | `5e5465a` | `frontend/src/app/main/ui/workspace` (282 files) — grouped toolbar zones and a production inspector, in a ClojureScript data layer that separates event from rendering |
| `xyflow` | `360f5b1` | `packages/system/src` (48 files) — one framework-agnostic graph core rendered by `react/src` and `svelte/src`. This is D107 as a codebase, and it is the shape that makes canvas / layer-tree / node-graph three renderings of one selection |
| `onlook` | `423e2e9` | `apps/web/client/src` (342 files) — the closest competitor by job description (canvas + code + publish in one window), so its top bar is the direct comparison for ours |

`Pin` resolved and wrote back every sha, so a later fetch is reproducible. The
trees under `reference/<name>/` are gitignored cache — deletable, re-derivable.

## Next unit

**Task 1**, in `kernel/scale/Scale.hx` — the `Justify` enum and the three `Style`
fields. It inherits Q1 and Q2 above, both already answered in the spec; neither
blocks implementation.
