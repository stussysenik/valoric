# NOTES: body — batch 4, seat C, 2026-07-31 (attended, main)

## What landed

Tasks 1–8, each verified-and-wired with a proof below. The body change is
now live: `tasks/Body.hx` derives the four registers into typed regions in
`DOCS/VALORIC.mdx`; `DOCS/lint.sh` enforces the register lifetimes; `verify.sh`
runs the lint; `DOCS/SALES.md` is the third rendering.

Files written by this seat (contract): `tasks/Body.hx`, `DOCS/lint.sh`,
`DOCS/SALES.md` (generated), `DOCS/VALORIC.mdx` §17 (regions via Body --write),
`openspec/changes/body/tasks.md`, this file. `verify.sh` edited (lint leg
added) — never run (DEVICE). README.md regenerated through the sanctioned
`haxe -cp tasks --run Readme` (task 6 demands current renderings); gen regions
never hand-edited.

## The four registers (design)

- `direction` — authored rows between `<!-- register:direction -->` anchors
  (capability, what and why — 27 live capabilities); the rendered
  `gen:direction` region adds Gate and Status. Status is ALWAYS derived:
  `built` ⇔ change folder + tasks complete + named gate script exists + a
  passing result on record (pass = value starts with `passed`/`pass`/`PASSED`
  or contains `ALL GATES PASSED`); `specced` = approved change, not built;
  `open` = no change folder. The capability→gate-evidence map is the `GATE`
  table in Body.hx (authored data, like Readme.hx's WAVES).
- `record` — `gen:record` folds DECISIONS.md / READINGS.md / session.log /
  lessons.md / journal.md into counts plus the open questions table
  (question, date, holder, closing act = the parked item's sitting prefix).
- `state` — `gen:state`: the pulse numbers, replicated from Readme.hx's tally
  (195→196 done · 93→92 open across the session — expr ticked 9/11 under me).
  Gates count uses the wider pass test, so it reads 76/88 where Readme.hx's
  `startsWith("passed")` would read fewer; the two renderings can differ on
  this one figure until Readme.hx adopts the same test (PM/QA's file).
- `demo` — authored rows (`register:demo`: noun, proves, artifact, from,
  URL); `gen:demo` adds the build date from the artifact mtime.

## Task proofs

1. **Body.hx** — compiles and prints; tally matches `status.sh` board exactly
   (same boxes, replicated tally); board-agree assertion prints per-capability
   evidence. `haxe -cp tasks --run Body --check` → `VALORIC.mdx current`,
   exit 0.
2. **Regions** — `--write` then `--check` green; deliberately staled
   `gen:state` (`196 done`) → `--check` exit 1 naming the region and the
   differing line (`on disk: 196` vs `derived: 195`); `--write` heals, exit 0.
3. **Status from evidence** — every capability derives a closed status; the
   no-folder law proven by seeding a `nowhere` row → derived `open — no change
   folder`; board agreement prints `board-agree: 25 of 28` including three
   evidence findings (below).
4. **DOCS/lint.sh** — check list with red proofs, each seeded red then green
   (all seeds removed; a seeded violation left in the tree would be a red
   gate):
   | Check | Red proof (verbatim FAIL) |
   |---|---|
   | register uniqueness (capability dup) | `register uniqueness: capability twice in direction: face(@303) — one register, one row` |
   | register uniqueness (demo noun dup) | `register uniqueness: demo noun twice: The served pages — one entry per artifact` |
   | register uniqueness (status word in demo) | `register uniqueness: demo source carries a status word (line 6: ... Seeded is built ...) — status belongs to direction` |
   | append-only records | `append-only: tasks/lessons.md — an entry was changed or deleted, not appended: - **Correction:** I drove spec artifacts...` (reword seed; Q22's in-place CLOSED pattern stays green — a superseding entry retaining the original verbatim is the legal correction, enforced as substring-after-id-cell over the whole diff) |
   | authored numerals (direction) | `authored numerals: direction source line 28: ... 2 layout tiles ... carries a digit — counts are derived` |
   | authored numerals (derived region) | `derived regions: stale: gen:state — ... 94 open ...` (seeded numeral; names region + line) |
   | roadmap words | `roadmap words: direction source line 28 ... coming soon ... — the word 'coming' names an arrival, not a capability` |
   | link resolution | `link resolution: DOCS/VALORIC.mdx — DOCS/nope-missing.md does not exist` |
   | orphaned records | `orphaned records: DOCS/ORPHAN-TEST.md — the body neither folds nor renders them` |
   | demo missing artifact | `demo: Seeded ghost — artifact missing: bin/nevermade.js` |
   | demo stale | `demo: Seeded stale — stale: artifact 2026-07-31 15:31 older than source 2026-07-31 15:32 — rebuild or unlist` |
   | demo dead URL | `demo: Seeded dead link — URL answers 404: a dead link must not ship: http://127.0.0.1:8011/bin/seedmissing.js` |
   | evidence fold (task 8) | `fold: range — gate record \`range_gate\` passed but tasks read 0/8; the stale-scale shape (2026-07-29) — tick the boxes or correct the record` (seeded via VALORIC_STATE, never the tracked state) |
   | open-question closing act | `fold: open question without a closing act: an open question with no sitting prefix — the seed — file it under DEVICE, REVIEW, DECIDE or SCHOLAR` |
5. **Demo register** — entry shape (noun, proves, artifact, from, URL, built);
   presence/freshness/reachability as above; absent `bin/` proven:
   `NOT PROVEN: demo register: bin/ absent — artifact presence, freshness and URL reachability not provable` with exit 0 (spec scenario, exercised by moving bin/ to /tmp and back).
6. **Three renderings** — `status.sh` board runs (derived from the same boxes
   the body reads); README live regions regenerated via `Readme` (129+/60−);
   `DOCS/SALES.md` generated by `Body --sales` containing ONLY built
   capabilities (kernel, ledger, mac, morph, scale, ship) and demos whose
   proved capability is built — a demo proving a specced capability is
   unreachable from SALES (found in first draft: "The workbench" proves
   workspace; filtered in `sales()`, the equality check in `Body --check`
   asserts the boundary). No list authored twice: SALES is a derivation; the
   lint's `Body --check` leg asserts file == derivation.
7. **verify.sh wiring** — Body Lint leg added after the Rundown Gate (edit
   only, never run). Cold-shell timings: 1.708s (two Haxe invocations) →
   1.262s after merging `--check` and `--fold` into one invocation →
   1.318s final. Budget 2s, no build.
8. **Fold** — the 2026-07-29 defect (board read `scale 0/6` at commit 2e70302
   with `scale_retarget` passed and the code built: 6 unticked boxes) is
   folded into the evidence check: any PASSING gate record whose prefix names
   a change folder reading 0 ticked tasks fails the fold (red above) and
   cannot be reported again. Green today; the scale-shape is structurally
   unrepeatable because the derivation now reads the record, not only the
   boxes.

## Gate outputs (verbatim)

`openspec validate body --strict` → `Change 'body' is valid`, exit 0.

`haxe -cp tasks --run Body --check` → `VALORIC.mdx current` + board warnings
below, exit 0.

`tasks/verify_layout.sh` → baseline 5 FAIL → end 4 FAIL, ALL FOREIGN, none
added by this seat (the fifth, `ui/verify_canvas.sh` inline-interpreter leg,
cleared when seat A's edits landed):
1. `unexpected language in the tree: backend/go.mod backend/main.go ... emitted goldens ... run/main.js run/vite.config.js` (recorded fork, tandem.md)
2. `a third language is authored inside: ui/verify_canvas.sh` (seat A's file)
3. `root is entry points only; these belong elsewhere: MUST.md exe.sh ScratchCount.hx` (ScratchCount.hx is a foreign untracked stray that appeared under this session — not written by this seat)
4. `script name off convention: exe.sh`

`DOCS/lint.sh` final green output (server up, all URLs reachable): 21 ok,
0 FAIL, exit 0. The three NOT PROVEN lines when no server runs are by design
(unreachability is not judged without a served build).

## NOT PROVEN

- Demo URL reachability when no server runs on 8011 (proven 200 on all three
  URLs this session with the served build up; the server was killed twice by
  outside action — restarted, PID 81749 on 127.0.0.1:8011, serving the fresh
  bin/ for the REVIEW sitting).
- That the statuses are the ones a person would give — the board is a
  rendering, never a verdict (lint footer).
- External http links in the body are not resolved by the lint (reported NOT
  PROVEN; the body currently carries none).
- Holder/date extraction in the open-questions fold is best-effort (clipped
  paren groups); the closing act (sitting prefix) is the enforced field.

## Findings for PM/QA

1. **Board vs evidence, 4 disagreements (board-agree 23/27)** — the board
   shows built on boxes alone; the evidence check says specced, with reason:
   - `body` 8/8 — its gate is `DOCS/lint.sh` (mapped), but no `body_gate`
     record exists yet. **Writing `body_gate: passed — <integration gate
     output>` into state.json.gates flips body to built** with no code
     change — the mechanism demonstrating itself.
   - `face` 5/5 — `face_tokens` is `respec pending` (its text does name
     "verify_ds green" but not in the passed-prefix shape). A
     passed-shaped face gate record (e.g. `face_gate`) restores built.
   - `nav` 10/10 — record `nav` is CONTESTED (fiction half). Cannot hold
     built while contested.
   - `studio` 6/6 — record `studio` is `OPENED AND IMPLEMENTED...`, a
     PM/QA-verified pass not in the passed-prefix shape. Rewording the
     record's lead restores built.
   These are the D124-class ticks this change exists to end; the derivation
   prints them every run until the records are normalized.
2. **README's WHAT map is a second authored capability list** — Readme.hx
   carries what/why strings duplicating the direction source. Readme.hx is
   PM/QA's file; the fold (WHAT reads the direction register) is the natural
   next unit.
3. **The loop should run `haxe -cp tasks --run Body` at step 5** beside
   Readme — the demo dates are volatile (artifacts rebuilt under the session
   went stale twice, each time caught and regenerated; that is the design).
4. **`expr` 9/11 and canvas.js rebuilds arrived from sibling seats mid-session**
   — absorbed by regeneration, no conflict. `ScratchCount.hx` at root is a
   foreign untracked stray (pre-existing session's), flagged by the layout
   gate; PM/QA may delete or file it.
5. `bin/site` regenerated fresh this session (73 pages — grew from 62 with the
   menu/feed multi-screen corpus); the served pages now match Site.hx.
## N-sales — the fifth register (2026-08-01)

User direction: "clearly express the business problems and what we're
offering." The sales rendering previously held only derived tables — it
never said why. The body now carries a fifth register, `sales`, authored
once in `DOCS/VALORIC.mdx` §17.5 (`<!-- register:sales -->`) and rendered
by `Body --sales` as the head of `DOCS/SALES.md`; the direction and demo
tables follow it, still derived. The spec table gains the row; the
"three renderings" requirement now names the sales register's prose.

Facts it draws from: the wound (§3), the compiler thesis (§1, §18),
act zero (§15), pricing (D9). Numbers are authored in the register and
duplicate §3 deliberately — the register is the sales home, §3 is the
thesis home; the lint's numerals rule covers direction/demo sources only.

Two things NOT done, by design: (1) no new lane in the lint for the
sales register — its prose is teacher-authored like §3, checked by the
derivation equality on SALES.md; (2) `scan & renovate` is described as
the service shape, not as a built capability — the Built/Demos tables
remain the only proof, and the NOT PROVEN footer names public hosting,
accounts and billing.
