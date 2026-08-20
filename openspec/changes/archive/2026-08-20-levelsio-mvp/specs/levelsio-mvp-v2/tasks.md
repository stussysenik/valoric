# Tasks: Levelsio MVP — Sellable Minimalist Version

> Refinement of `levelsio-mvp`. The original loop works (13/13). These tasks make it
> **sellable**: alive generation, real content, drag-and-drop editing, agency landing.
> Each task is a shippable vertical slice. Fewest LOC that proves the potential.

## Content + feel (highest leverage — do first)

- [ ] T1. Vertical-specific templates — restaurant shows menu+hours+location, shop shows
      products+pricing, portfolio shows work+about, blog shows posts+subscribe, service
      shows offer+cta. Real copy (dish names, prices), not "Features/Fast/Simple".
- [ ] T2. Generation build-up — served page streams sections in (hero → content → actions),
      ≤250ms each, 800–2000ms total, with a progress affordance. Deterministic output,
      animated rendering (D86). **DONE** — `Site.hx` keyframe + bootstrap stagger JS;
      code-verified in served HTML (`valoric-section-in`, `body.built`).
- [ ] T3. Inline text edit — click text on a served page, type, writes one ledger event,
      persists on next serve. The simplest edit that makes it a *tool*.

## Drag-and-drop (the #1 paradigm)

- [x] T4. Section reorder — drag a section vertically by its handle (appears on hover),
      drop to a new position, others reflow. Re-derived in JS, not imported (D107).
      `Ir.reorderKids` (pure, in `Ir.hx`) recomputes the moved child's fractional pos;
      `Web.reorder` applies it to `rt.app` and re-sequences the `#page > div` nodes.
      Pointer drag tracks the hand via a stable origin (no chase-tail), clamps to the
      page, and lands on sibling midlines. In-memory only — the served runtime carries
      no Ledger (same seam as press/edit), so undo/persistence is NOT PROVEN here.
      Verified: `TestIr.reorder` (red-first) · served page carries the drag runtime
      (curl) · `kernel/verify_ircore.sh` ALL GATES PASSED · `verify_deploy.sh` 13/13.

## Conversion surface

- [ ] T5. Agency landing copy — headline/subhead name the agency workflow, show real example
      outputs, zero jargon. (Mostly done in index.html — verify + screenshot-gate.)

## Verify

- [ ] T6. `verify_sellable.sh` — landing has no jargon, generation build-up plays, a generated
      page says the prompt's name, drag-reorder persists. Red-first where it proves something.
