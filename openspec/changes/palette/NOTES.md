# NOTES: palette

## Tasks 1-4, 6 closed 2026-07-29 (student)

`Paint` is the closed sum; `Style.bg`/`fg` are `Option<Paint>`. The compiler
found every construction site — four in fixtures and generators, two in `Ser`,
one in `Parse` — so the widening was mechanical, not archaeological.

Task 4 landed inside `TestScale.crossChecks` rather than as new shell in
`ds/verify_ds.sh`: the face gate already runs `TestScale`, and the check is a
set equality between the tone enums and `ds/tokens.json`'s ramps, which is Haxe
work, not `sh` work (tooling law). Adding a ramp key without a tone, or a tone
without a key, now fails.

Two assertions encoded the law this change repeals — `"color is roles only —
hex and ramps are unrepresentable"` — and were rewritten. Hex stays refused; a
tone the ramp lacks (`blue-35`) is refused as an unknown word, path-qualified.

Scale 199/0 (was 95).

## Finding: a live count cannot be displayed

`Fix.tracker`'s header was meant to show `habits` as a running total. Gate 2
refused it, correctly:

    edges[0].slot: count yields int, slot text wants str

`FCount` yields `int`, both text slots want `str`, and an edge carries exactly
one `fn` — so there is no way to compose `count` with `show-int`. A running
total, the single most common thing a demo app displays, is unsayable today.

Not worked around: the edge was removed and the header carries a static word.
This is a vocabulary gap, not a palette gap, and it belongs to whichever change
owns the λ set — `data` is the closest owner. Options are a composed edge
(`fn` becomes a small pipeline) or an `FShowCount` that yields `str` directly;
the second is one enum member and no new shape, so it is the cheaper of the two.

## Open

- Task 5, the chrome-neutrality gate: `ui/` source must name no non-`PRole`
  paint. Not written — the law currently rests on prose, which is the defect
  this project keeps finding. Tracked, not done.
- Task 7's root gate run and the visual judgment, which stays the user's.
- `NOT PROVEN:` how the tracker looks. It parses, round-trips byte-identically,
  and wears six ramps with zero chrome semantics; whether it reads as an app a
  person would want is the live review.

## Handoff — what a fresh session picks up (2026-07-29)

State: tasks 1-4 and 6 done, gates green. Root `verify.sh` ALL GATES PASSED
across Layout, Rundown, Face, Ledger, Kernel, Scale, Canvas, Ship, Mac.
Scale 199/0. `kernel/corpus/tracker.json` exists and round-trips.

Remaining, in order:

1. **Task 5 — the chrome-neutrality gate.** Grep `ui/` source for a `Paint`
   constructor that is not `PRole`; fail naming the file and the paint. Add it
   to `ui/verify_canvas.sh`. Red/green: painting one chrome panel `PBlue(Bl40)`
   must fail. Until this exists the neutral-chrome law rests on prose only.
2. **Task 7 — paste the root gate output into this file** and hand the face to
   the user's live review. The loop may never mark a visual gate passed.
3. **Wire the tracker into the face.** `ui/` still loads the counter document.
   Until the workbench can open `kernel/corpus/tracker.json`, the colour exists
   in the kernel and nobody can see it — which is the whole point of the change.
   This is the highest-value item on the list and it is not yet a task here
   because the document-open path belongs to `workspace`/`editor`, not
   `palette`. Name it there before implementing.

Do NOT run root `verify.sh` while editing — `mac/verify_mac.sh` launches
`Valoric.app` and throws a window on the user's screen. Subsystem gates only
(`haxe --class-path kernel --main tests.TestScale --interp` covers this change),
root gate once at the end. Recorded in `CLAUDE.md` under "Testing Cadence".

## Adjacent findings this session produced

- **A live count is unsayable** (above). Belongs to `data`. `FShowCount`
  yielding `str` is one enum member and no new shape.
- **`golem` is blocked by an over-scoped gate.** `tasks/state.json` parks it on
  the D49 designer-process scholar pass. That gate was written to protect
  `studio`'s "elaborate, revealing, together" prose; the golem proposal is a
  provider behind `Repair.parseWithRepair`'s existing `Proposer` typedef, which
  the kernel already proves 17/0, and it returns bytes that face gate 1 and
  gate 2 like any other bytes. Recommend splitting the park: `studio` stays
  gated, `golem` does not. The GLM key is already in `.env.local`. Claude's
  confidence the split is correct: 0.85. User's call — it is a park the user set.
