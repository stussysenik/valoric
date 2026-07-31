# morph — NOTES

## Spec purpose (held here 2026-07-30 by agent D — the delta file must hold deltas only)

`openspec validate morph --strict` failed on the format, not the content: the spec opened
with a title and a `## Purpose` section, so the validator found no delta section and
reported zero deltas — which would have refused the student session that implements it.
`## Requirements` is now `## ADDED Requirements` and the purpose text moved here. The
requirements are unchanged, word for word. `nav` was written with the same defect and
corrected the same way; the archived `2026-07-30-editor` specs show the convention.

Purpose, as written by the teacher session of 2026-07-30:

> A second generation reshapes a running app while the user's work survives. Mount starts
> state at each cell's `init`; remount carries forward the value of every cell whose
> identity and type both survive. This is the product's one structurally exclusive claim:
> changing your mind does not cost you what you already did.

---

# Implementation 2026-07-30 (agent B)

All 9 tasks closed; `kernel/verify_morph.sh` ALL GATES PASSED. `TestMorph` 29/0, and
the editor's own suites unchanged at `TestEdit` 156/0, `TestHist` 33/0,
`TestProject` 1227/0. Agent D's format fix above landed mid-implementation; the
requirements were unchanged word for word, so nothing here was re-derived.

Artefacts: `kernel/eval/Morph.hx` (the policy), `kernel/tests/TestMorph.hx`,
`kernel/tests/golden/morph.txt` (90 corpus pairs), `kernel/verify_morph.sh`, one leg
in `verify.sh`.

## N1 — the prior art carries by key presence; `eqTy` is a correction, not a port

`reference/ir-experiment/src/ir/state.nim:349 carryForwardState` carries every
top-level state key "where BOTH have the key" — **no type check**. Derived
collections are never carried; `newStore` recomputes them, which our `Eval.pulse`
already matches.

So task 3's predicate (`id in both && Ir.eqTy(oldTy, newTy)`) is not a port of M5. It
is the mechanism M5 lacks, and the falsification shows why it must exist here:
removing it does **not** merely carry a stale value — `Eval.pulse` *refuses the
write*:

    cell "count" is str, the write holds int

The type ladder below already refuses coercion, so a presence-only carry is not lax
in this kernel, it is **unrepresentable**. `survive()` is what turns an impossible
write into a clean reset to `init`. Recorded because the spec presents M5 as the
shape to port, and on this one point the spec is ahead of its source.

## N2 — a mechanism the spec does not cover: navigation is not a cell

M5 carries one thing besides state: `adopt` preserves `r.current`, the open screen,
separately (`dom.nim:223`). Our survival record is cells only, and the open page /
selection lives in `ui/Shell` session state, not in `App.cells` — so nothing in the
morph spec says what happens to *where the user was standing* when a generation
reshapes the app.

Not improvised around: `Morph` leaves session state alone, which today means a morph
cannot move the user's page because it cannot see it. Filed as **Q-morph-1**.

## N3 — `Doc.morph` was a second copy of this policy, and is now a delegation

`ui/Hist.hx` carried its own carry-loop (`Eval.init` plus an `eqTy` filter over
`cellTy`) written during editor 5.1. Identical rule, second body — the defect D40
names, and the seam where an editor move and a generated document would silently
drift on what survives. It is now `return Morph.remount(rt, doc);`.

Behaviour-preserving, proven by the editor's suites staying at their recorded numbers
(156/0, 33/0, 1227/0) with no test edited.

## N4 — the gate's own defect, same class agent A hit in the same hour

The `edit` leg was first written as `if haxe … | tail -1; then` — which tests
**`tail`'s** exit status, not the compiler's, so the leg could never fail. Found
before the gate was trusted, fixed by capturing output and reading `$?`, then proven
red by asserting `false` in `TestEdit.main`.

Agent A hit the identical defect in `kernel/verify_golem.sh` the same hour (golem
NOTES N7), independently, after their earlier fix of unconditional `ok` summaries in
`verify_layout.sh`. Written to `tasks/lessons.md` as a general law, because it is
clearly not a property of any one gate.

## N5 — what the corpus golden does and does not exercise

All ten corpus apps are representable (90 ordered pairs). The golden is strong on
`kept`/`added`/`gone` but **`retyped=0` on every one of the 90 pairs** — no two
corpus documents declare the same cell id at different types. The reset-on-retype law
therefore rests entirely on `TestMorph.retypedResets` and the RED 1 falsification,
not on the corpus. Named rather than papered over; a corpus app built to collide a
cell id at a new type would close it.

## Open questions

- **Q-morph-1 (2026-07-30, teacher).** A morph carries cells. It does not carry the
  open page or the selection, which are not cells (N2). When a generation drops the
  node the user had selected, what should the selection become? Closed by a spec
  sentence in `workspace` or `morph`, not by a student. Confidence that leaving
  session state untouched is adequate for now: 0.7.
- **Q-morph-2 (2026-07-30, agent).** `Morph.morph(rt, bytes)` is the gated entry a
  generation's output would use, and **nothing calls it yet** — the golem's bytes
  reach `Repair`, not `Morph`. Joining them is one call site in whatever surface
  invokes a golem, and no wave schedules that surface.

## Next act: archive

All 9 tasks are closed and `kernel/verify_morph.sh` is green, so morph is
implementation-complete and should not linger in flight (D69). Agent B did **not**
archive it: `openspec/specs/` was being written by agent A in the same window (six
editor living specs, then golem's), and a shared directory is exactly the lane that
produced the 4.4 collision. Archiving is one clean act for whoever holds that
directory next — nothing about it is blocked.

## What no gate here proves

- **That a morph is ever invoked by a person.** There is no control that reshapes a
  running app; `Doc.morph` is reached by the editor's structural edits only. D44 is
  not at risk — nothing new is displayed.
- **Survival across a retype in a real document** (N5).
