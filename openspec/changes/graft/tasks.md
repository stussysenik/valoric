# Tasks: graft

> **Language: Haxe (D1 agreed).** Depends on: `workspace`, `canvas`, `editor`,
> `palette`.
> Implementation in a fresh student session — never this one.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/graft/NOTES.md` and stop that task — never improvise around
it.

Gate for every task below is `ui/verify_canvas.sh` unless named otherwise.
Never run root `verify.sh` mid-change: it launches `Valoric.app` on the owner's
screen. It runs once, at the end.

- [x] 1. `ui/Shell.hx` — extract the artboard's press/move/release handler
      (`:548`–`:600`) into one function parameterised by canvas, hit list and
      the coordinate scale, and bind it to both `cv` and `gcv`. Drop `gcv`'s
      `role="img"`. Test: exactly one `onpointerdown` literal serves both
      canvases (grep), and a press inside a graph node's rect selects that node
      while a press on empty lattice clears the selection.

- [x] 2. `ui/Project.hx` — submit hit rects for the graph scene in the shape
      `Project.at` already consumes, alongside the graph's draw submit. Test:
      `Project.at` resolves each of `counter.json`'s three parts from a point
      inside its drawn rect, and resolves null between them.

- [x] 3. `ui/Shell.hx` — palette rows dispatch `Insert` with the `NodeKind` the
      row was derived from, through the command registry, not a direct call. A
      kind the grammar cannot hold does not render. Test: the palette's rows and
      `Insert`'s offered kinds are equal and same-ordered off one call; the
      `Button` row places a `btn`; the palette path references no
      ledger-writing symbol but `Ops.applyOp` (grep).

- [x] 4. `ui/Edit.hx` — the attachment rule: into the selection when it can hold
      children, beside it when it cannot, at the root when the selection is
      empty. One op through `Ops.applyOp`, both gates before it becomes state.
      Test: the three placements land where the spec says; a placement with no
      legal attachment shows the refusal sentence, adds no node, and leaves the
      version unchanged.

- [ ] 5. `ui/Edit.hx` + `ui/Shell.hx` — drag from node to node proposes one
      edge through `Ops.applyOp`; gate 2 refuses illegal ones with no state
      change; release on empty lattice resolves as a move; a press inside the
      movement threshold stays a selection. Test: all four outcomes, plus edge
      count and version unchanged on refusal.

- [ ] 6. `ui/Shell.hx` — the palette's input selects a part by exact node id
      over the command registry. An unmatched name leaves the selection and
      renders no error string. Test: `cnt` selects `cnt`; a node's visible text
      does not address it; an unknown name is inert.

- [ ] 7. `ui/Main.hx` — the document comes from the ledger, with an empty
      document when the ledger holds none. Remove the `"counter"` resource as a
      document source. Test: no `ui/` module names `counter` or a
      `kernel/tests/golden/` path as a document source (grep); an empty ledger
      opens a document whose part count reads `0` with no chrome string about
      emptiness; a part placed into the empty document survives a reload.

- [ ] 8. `ui/Shell.hx` — one page declaration; the rail, the menu groups and the
      positional ⌘n chords all derive from it. Test: nth rail button, nth menu
      item and ⌘n name one page; a fourth page appended to the declaration
      yields a fourth button, a fourth menu item and a working ⌘4 with no other
      source change; exactly one array literal enumerates the pages (grep).

- [ ] 9. `ui/Shell.hx` — replace the native `select` device control
      (`:1085`) with a drawn control on the density scale, and remove the host
      scrollbar and default focus ring from every region. Test: no `select`
      element is created anywhere in `ui/` (grep); the preset commits in one
      gesture and its label carries its value; an overflowing panel scrolls
      inside an unchanged box with no host scrollbar; a keyboard-focused control
      draws its own focus state.

- [ ] 10. `ui/Shell.hx` — node drags quantised to `Tok.unit()`, so a released part
      sits where a re-run would put it (D68 rule 4). Test: a drag released between
      two unit multiples commits to the nearest one and reproduces on re-run.
      The **viewport acts moved to `place`** (D35 agreed 2026-07-30). `Pan`, `Fit`,
      `100%`, alignment, distribution and the camera belong there and are not built
      here: they need a scene transform, and `st.zoom` is a CSS scale on a DOM box.
      Building them against that scale is work `place` deletes. Leave `Zoom In`/
      `Zoom Out` exactly as they are.

- [ ] 11. `ui/Shell.hx` — the frame rendering as one closed value on `St`:
      `device` (bezel from `Tok.bezelBand()`/`Tok.bezelRadius()`) or `screen`
      (hairline edge, no bezel), switched from the surface in one gesture, its
      control labelled with the rendering in force. Test: switching leaves every
      other region's box byte-identical (the D68 dump-toggle-dump assertion);
      the preset survives a round trip; the label names the value.

- [ ] 12. `ui/verify_canvas.sh` — the acting-control gate: every control named
      in the spec is driven through the scripted harness and asserted to have
      *changed the document*, not merely to carry a handler. A rendered control
      with no command bound exits non-zero naming it. Print `NOT PROVEN:` lines
      for multi-touch, non-Chromium engines, and all face judgment.

- [ ] 13. **Land it.** Paste the gate output into NOTES.md, check these boxes,
      update `tasks/state.json`, append one `tasks/session.log` line. Then run
      root `verify.sh` once and hand the served URL to the owner — the face
      verdict is the owner's, never the session's.
