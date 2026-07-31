# nav — tasks

Student session. Implement `specs/nav/spec.md` exactly. Ambiguity is a bug in the spec —
flag it, never improvise. Read `reference/ir-experiment/SPEC.md` (screens, `navigate`,
and the snapshot lesson at lines 191/353) before writing; the mechanism is a port.

**Sequencing:** run after `golem` lands. This change edits `kernel/ir/Ir.hx`,
`kernel/ir/Parse.hx`, `kernel/eval/Eval.hx`, `kernel/eval/Site.hx` and `ui/Project.hx`;
`ui/` must be held by one agent only (measured, `data/NOTES.md`).

**Gates:** no new `verify_*.sh`. Kernel legs join `kernel/verify_corpus.sh`, site and
chrome legs join `ui/verify_canvas.sh`. Do not run root `verify.sh` until the unit is
finished. Every leg offline; every new leg proven red before it is trusted.

- [x] 1. Add `NScreen(at: CellId, kids: Array<ChildEntry>)` to `NodeKind`. Compile with
      no `default` added anywhere: the break list is the task list. Measured precedent —
      `NEach` broke 7 exhaustive switches in `ui/Project.hx` plus one over `ActionData`.
      Record the actual list in `NOTES.md`.
- [x] 2. `Parse` and `Ser` read and write the kind; `Ir` equality and copy paths handle it.
      Prove a two-screen document round-trips byte-identically, and that the `App` key set
      is still exactly `{cells, edges, root, v}` with `v == 0`.
- [x] 3. Gate 1: refuse zero kids, duplicate kid ids, an `at` naming no declared cell, and
      an `at` cell that is not `TStr`. Four fixtures, four refusals, each shown red.
- [x] 4. Gate 2: refuse an `at` cell whose `init` is not `VStr` of some kid id. No
      first-kid fallback — prove the ambiguous document is refused, not repaired.
- [x] 5. Gate 2: refuse every `ASet` into a router's `at` whose literal names no kid, and
      any non-`VStr` set into it. This is the dead-link proof; the red fixture is a button
      pointing at a screen that does not exist.
- [x] 6. Gate 2: refuse a router descended from a router, and a router descended from an
      `NEach` (reuse `Parse.indexInsideEach`, `Parse.hx:84`). Two red fixtures.
- [x] 7. `Eval.init` seeds every kid of a router; layout and paint visit only the kid named
      by the `at` cell. Prove an edge into an offscreen screen parses, and that no node
      inside an offscreen screen has a hit box.
- [x] 8. `ui/Project` lays the shown screen; the layers tree lists every screen with the
      current one marked. New chrome leg in `ui/verify_canvas.sh`: dump every chrome
      region's box, navigate, dump again, assert byte-identical (D68).
      DONE 2026-07-31: the served page's `nav` self-test opens a two-screen document,
      dumps ten chrome boxes, presses the link, dumps again and leaves both dumps on
      the verdict element; `Audit.hx` compares the bytes itself and names the region
      that moved. Two falsifications red in `ui/verify_canvas.sh` (a one-byte drift,
      a missing dump). ⌘Z on the same path returns the prior screen. See NOTES.
- [x] 9. `Site.hx` emits one page per screen with `at` initialized per page, and a
      navigation button emits as a link between those pages. Prove the served
      multi-screen app navigates with JavaScript disabled, and that every router-free
      corpus document's site output is byte-identical to today's.
- [x] 10. Corpus: give `menu.json` a real router so its three dead `url` fields become
      links, and lift `feed.json` to an application per `data/proposal.md:39`. Extend
      `kernel/verify_corpus.sh` — representable count, page count per document, and a
      fold leg proving a ledger navigated to `card` reopens on `card` with no new wire
      field.
