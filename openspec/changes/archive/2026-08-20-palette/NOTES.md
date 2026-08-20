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

## Task 5 — chrome-neutrality leg landed (batch 9, seat C, 2026-08-01)

`ui/verify_canvas.sh` now carries a `chrome neutrality` leg, placed with the
token-law block because it is the same class of check: a grep over source for a
vocabulary that does not belong there. Re-derived from `ds/lint.sh` leg (d)
(`colour groups in a mode pack`), which refuses a colour group name in
`ds/modes/*.json` for the same reason at the file grain — one mechanism, two
renderings, not a second invention.

```
TONED=$(grep -rnE '\bP(Ink|Paper|Blue|Amber|Green|Red)\b' ui --include='*.hx' | grep -vE '^[^:]+:[0-9]+: *//' || true)
```

The six toned constructors of `Scale.Paint` are the whole non-`PRole` surface,
so the enum's own member list is the leg's list. Scoped to `*.hx` — the gate
script lives in `ui/` and names all six itself. Comments may name a tone; the
exclusion is the one the no-stack leg already uses.

**State of the tree it was written against:** `ui/` names no `Paint` at all
today — chrome reaches colour through `ColorRole` in `ui/Backend.hx` (7
references). So the leg is green by construction and its job is to keep it
that way, which is why the red proof below matters more than the green one.

**Red/green, both watched print.** Violation planted in a scratch copy at
`/private/tmp/.../scratchpad/t2/ui/`, never in a tracked file — six seats share
this working tree.

Red — one chrome panel painted `PBlue(Bl40)` (the task's own scenario):

```
--- chrome neutrality (ui/ names no toned paint) ---
FAIL: ui/ names a toned paint; chrome marks state with a role, a creation wears a tone
.../t2/ui/Backend.hx:356:  static var panelFill = PBlue(Bl40);
```

Green — violation removed, a comment naming `PBlue(Bl40)` left behind, proving
the comment exclusion does not swallow real code and does not fire on prose:

```
--- chrome neutrality (ui/ names no toned paint) ---
PASS: every paint named in ui/ is a PRole — the chrome is achromatic
```

Green on the live tree, run verbatim as extracted from the gate file:

```
--- chrome neutrality (ui/ names no toned paint) ---
PASS: every paint named in ui/ is a PRole — the chrome is achromatic
```

**Task 5 ticked. Task 7 (the root gate) is not, and was not attempted** — see
the blocker below.

## Task 7 — still NOT ticked, and this time the reason is the gate itself (batch 14, seat C, 2026-08-01)

Task 7's Gate line names root `verify.sh`. This seat's contract forbids
running it — it launches `Valoric.app` on the owner's screen and is the
user's instrument — so the task stays unticked and the tick is not
mine to make. What was run instead, as the palette's subsystem evidence:

- `bash ds/verify_ds.sh` → **exit 0, ALL GATES PASSED** (token-law, tone
  tables, lint) — the palette change's design-system half.
- `bash tasks/verify_layout.sh` → exit 1, but every FAIL names paths outside
  this change (`backend/`, `run/`, `MUST.md`, `exe.sh` at the root, plus a
  stray untracked `--class-path/` directory created 2026-08-01 01:32 by a
  stray haxe output — proven pre-existing: the same 4 FAILs at HEAD in a
  throwaway worktree). Not palette's red; reported, not debugged.
- `bash sync/verify_ship.sh` → **exit 0, 36 PASS / 0 FAIL** (the steel
  thread the demo's "the URL serves" runs on).

The `NOT PROVEN:` line for visual judgment still stands — whether
`kernel/corpus/tracker.json` reads as an app a person would want is the
user's live review, and no gate may take it. Remaining for whoever holds
the root gate: run `verify.sh`, paste the output here, tick 7.


**Blocker, and it is the gate's own correct refusal.** `ui/verify_canvas.sh`
exits 1 at line 11 for the whole of this session:

```
REFUSED: the review port 8011 is bound — the gate waits for the review to end
```

The user's review server (`python3`, PID 70590) is live on 8011 and `bin/canvas.js`
is the artifact under their eyes. Overriding `REVIEW_PORT` would rebuild it
mid-review, which is the exact thing that refusal exists to prevent, so the full
gate was never run and its baseline is `exit 1, 0 PASS, 0 FAIL` — identical
before and after this change. The new legs were proven by extracting the two
sections verbatim from the gate file and sourcing them with the gate's own `RES`
and `PASS` variables. Whoever runs the full gate next runs it after the review
ends; nothing here is waiting on code.
