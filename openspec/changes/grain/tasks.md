# Tasks: grain

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `canvas` (built),
> `editor` (selection + `Edit.prop`), `place` (`ui/Cam.hx`). If `place` has not
> landed, do every task here against the existing `pick()` mapping in
> `ui/Shell.hx:566` and leave the camera substitution to `place`; say so in the
> gate output rather than silently using CSS scale.

MATLAB law: one step → compile → run its test → inspect the state → next. Never
commit or stage in an attended session. If the spec is ambiguous, write the
question to `openspec/changes/grain/NOTES.md` and stop that task — never
improvise around it.

**Do not run root `verify.sh` mid-change.** `ui/verify_canvas.sh` is the gate for
every task here; the root gate runs once, at task 12.

Read before starting: `openspec/changes/grain/specs/grain/spec.md` (the law),
`DOCS/READINGS.md` § The intent continuum (why each rule exists),
`CLAUDE.md` § Face Law (the string and density rules every control obeys).

- [ ] 1. `ui/Grain.hx` — the type. `enum Grain { GProp; GNode; GTree; GDoc; }`,
      `LADDER`, `widen`, `narrow` (both clamp at the ends, never wrap), and
      `next` (wraps — the dial press uses it). Pure, no DOM, no `St`.
      Test `ui/tests/TestGrain.hx`: the ladder is four rungs in order; `widen`
      at `GDoc` and `narrow` at `GProp` are identities; `next` at `GDoc` is
      `GProp`. Runs under `haxe -cp . --main ui.tests.TestGrain --interp`.

- [ ] 2. `Grain.reach(app, sel, g)` — the resolver, per the spec's total table.
      Document order via `Project.order`, no duplicates, `[]` for a null
      selection below `GDoc`. Descendants are walked through the existing
      `NodeKind` cases in `kernel/ir/Ir.hx` — use the same walk shape as
      `Edit.subtree` rather than writing a second traversal.
      Test: subtree order for a nested document; empty at each rung with a null
      selection; `GDoc` returns exactly `Project.order(app).length` ids.

- [ ] 3. `St.grain` in `ui/Shell.hx` — the field, defaulting to `GNode` in
      `start()`, carried through `dup(s)`, surviving `go()` (page switch).
      Two registry rows in `table()`: `Widen` (`ArrowUp`) and `Narrow`
      (`ArrowDown`), with acts in `act()` that set `st.grain` and rebuild.
      Test `ui/tests/TestShell.hx` (extend): grain survives a page round-trip;
      the two commands appear in `commands()` with their keys; the document
      bytes are unchanged by any grain move.

- [ ] 4. `Grain.say(app, sel, g): String` — the dial's label, per the spec's
      four-row table, built from `Say.kind`. Never emits `GNode`, `grain`,
      `node` or `scope`; ≤32 characters; truncates with the existing `clip`.
      Test: one assertion per rung over a fixture document; a negative
      assertion that the forbidden strings never occur in any output.

- [ ] 5. `ui/Cuff.hx` — `Cuff.at(box, region, size)` per the spec's three
      placement rules plus the 8px clamp, all integer device pixels. Pure.
      `Cuff.rows(app, sel, g)` returns the ordered row model: the dial, then the
      kind-scoped commands, then `Delete`. A row is
      `{name: String, cmd: String}` — a name and the registry command it
      dispatches, nothing else.
      Test `ui/tests/TestCuff.hx`: above by default; flips below when the box
      sits within 12px of the region top; pinned and clamped when both fail;
      geometry identical across a short and a long dial label.

- [ ] 6. The cuff's DOM in `ui/Shell.hx` — one 24px row in the overlay layer,
      built from `Cuff.rows`, each control through the existing `ctl()` so the
      glyph-plus-label rule and the aria label come for free. Placement from
      `Cuff.at` in scene coordinates through `Cam.screen`. It renders at every
      grain, anchoring to the artboard box when the selection is null.
      Test: every control's press dispatches a registry command (none inert);
      the cuff's label set and the inspector's label set do not intersect.

- [ ] 7. `Edit.kill(app, id)` and `Edit.twin(app, id)` — pure, per the spec.
      `kill` reuses `pluck`. `twin` copies the subtree through `Ir.copyApp`'s
      entry copier, mints every id in the copy through `Edit.mint`, and inserts
      immediately after the original using the existing `rank`/`Ir.mid`
      fractional index rule. Both return `null` for the root.
      Test `ui/tests/TestEdit.hx` (extend): duplicate is byte-deterministic
      across two runs; root refuses in both functions; a killed subtree removes
      exactly its own ids and no sibling's.

- [ ] 8. `Delete` and `Copy` on the registry, dispatched at the current grain.
      `Delete` at `GNode` removes the selected node; at `GTree` removes the
      subtree; at `GDoc` it is not offered (the root cannot be removed, and a
      control that refuses on every press is a dead control). Both go through
      the one seam: pure rule → `morph` → `into`. A refused move renders the
      kernel's own refusal in the status strip and writes nothing.
      Test: the grain-respecting scenarios from the spec; one undo restores a
      `GTree` delete in one step.

- [ ] 9. `ui/Grip.hx` — the enum, `Grip.set(app, id)` (only grips whose property
      the kind carries), hit boxes in scene coordinates, and
      `Grip.moved(app, id, g, dx, dy)` stepping one rank per 24 scene pixels
      along the grip's axis, clamped at both ends of each closed scale.
      Ranks come from `Ir.ranks`; the measure scale from `kernel/scale`.
      Test `ui/tests/TestGrip.hx`: a 500px drag from any start lands on a legal
      rank; the ends clamp without refusal; a text part yields no `GapBefore`;
      the same delta produces the same rank change at every zoom.

- [ ] 10. Grips drawn and dragged. The overlay draws `Grip.set` for the
      selection; pointer-down on a grip marks the gesture, motion previews the
      rank with its noun in the status strip, pointer-up commits one step
      through `Edit.prop` and the one seam. Pointer handling joins the existing
      single pointer contract in `pick()` — do not add a second handler.
      Test: one drag across four ranks is one undo; the status strip reads the
      rank noun during the drag; the region box dump is unchanged by drawing,
      dragging and clearing grips.

- [ ] 11. The grain outline in the overlay — every id from `Grain.reach` at the
      current grain, the selected one at full hairline and the rest dimmed.
      Test: widening outlines the subtree, changes no property, and returns
      identical document bytes.

- [ ] 12. `ui/verify_canvas.sh` — the five discontinuity assertions from the
      spec's last requirement, each printing its own line, plus the D68 region
      dump comparison and the Face-Law string check over every cuff string.
      Assertions that depend on `place` print `NOT PROVEN` with the reason when
      `ui/Cam.hx` is absent. Then, once and only here, run root `verify.sh`.

- [ ] 13. Records. Check every box above that is verified-and-wired, write the
      handoff to `openspec/changes/grain/NOTES.md` (what landed, what the gate
      proved, what it printed as `NOT PROVEN`, and the next task by number),
      update `tasks/state.json`, and append one line to `tasks/session.log`
      using `$(date "+%Y-%m-%dT%H:%M%z")` read from the shell.
