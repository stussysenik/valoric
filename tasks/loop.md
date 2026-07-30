# Loop Contract

Read at the start of every autonomous iteration, before any other file. Governs unattended runs only; an attended session follows `CLAUDE.md` unchanged.

Executed by `tasks/night.sh`: one headless `claude -p` process per unit, so each unit
starts at zero context. The 200k ceiling below is therefore a scope rule, not a
summarization strategy — a unit that needs more than one context has been scoped wrong.
`DOCS/FACTORY.md` is the operating manual around this contract.

## Iteration shape

One iteration does exactly one unit of work, then ends. A unit is one of: one spec drafted, one task in a `tasks.md` implemented, one gate repaired, one research pass distilled. Never two.

1. Read `tasks/state.json`, this file, and nothing else yet.
2. Pick the single next unit from `state.json.next`, honouring wave order and the `blocked` flag.
3. Do the work.
4. Verify it — the unit's own gate, not the whole suite.
5. Record: `state.json` updated, one line appended to `tasks/session.log`, `tasks/todo.md` §Review appended, then `haxe -cp tasks --run Readme` so the committed unit carries a rundown that matches it (`verify.sh` gates this; never hand-edit a `<!-- gen: -->` region).
6. Commit (see Git).
7. End the iteration. Do not start the next unit.

The iteration must be resumable from disk alone. A successor that never saw this conversation reads `state.json` and continues — if that is not true after step 5, step 5 is incomplete.

## Record integrity (audit 2026-07-27 — these are the failures already seen)

Nothing may be recorded as passing that a command did not just print.

- **Never write a gate result you did not observe this iteration.** `state.json`
  once carried `ship_retarget: validate green` while `openspec validate ship
  --strict` failed. If a gate is not re-run, its old text is copied verbatim and
  left alone — never upgraded, never restated as fresh.
- **`openspec` is a real binary at `~/.bun/bin/openspec` (v1.2.0). Do not use
  `npx openspec`** — it resolves to nothing and prints "could not determine
  executable to run", which reads like a spec failure and is not one.
- **Validator quirk**: `SHALL`/`MUST` must appear on the *first line* of the
  paragraph under `### Requirement:`. Body-only usage fails `--strict`. Reword
  the first line; never weaken the requirement to satisfy the parser.
- **`verify.sh` does not run `openspec validate`.** They are two records and can
  disagree. A unit touching a spec runs `openspec validate <change> --strict`
  itself and records that result separately from the `verify.sh` line.
- **session.log format is fixed**: `YYYY-MM-DDThh:mm+0200 ROLE summary`, local
  offset only, one line, appended never inserted. File order is authoritative.
- **`openspec/changes/edit/` is superseded (D27) and must never be implemented** —
  its 9 tasks are Nim and violate D1. See the stop header in its `tasks.md`.
- Anything discovered mid-unit that a later unit must not lose goes into
  `state.json.carry` before the iteration ends, not into prose.
- **Never write a question into `state.json.next`** (D69). `next` holds only units
  the next agent can close. Anything needing the user goes to `parked`, prefixed
  with its sitting — `DEVICE`, `REVIEW`, `DECIDE`, `SCHOLAR` — so `status.sh`
  groups it. A `MISFILED` line on the board means a previous unit broke this.
- **A verdict reached is a verdict recorded.** If a unit decides that a change is
  workable, superseded, or blocked, that goes to disk with its date. The next unit
  reads it; it never re-derives it and never re-raises it with the user.

## Context budget

Ceiling is 200k per session. The mechanism is scope, not summarization.

- Read only the one change directory in play. Never re-read `DOCS/VALORIC.mdx` whole inside an iteration — read the section `state.json.notes` names.
- Never re-read a file whose conclusion is already recorded in `state.json`.
- Files over ~400 lines: extract with `rg`/`jq`/`sed -n`, never a full `Read`.
- Gate output is piped through `tail -20`. Full logs never enter context.
- Hard stop: past ~40 tool calls or ~15 files opened in one iteration, finish step 5, commit, and end early. A half-unit recorded honestly beats a whole unit that blows the window.
- State written to disk is the only memory that carries between iterations. Conversation history is assumed lost.
- **A dirty tree at iteration start is not yours.** `night.sh` kills a unit that
  passes its `MAX_MIN` wall, which can leave edits uncommitted. Finding
  uncommitted work that `state.json` does not account for means the previous
  unit was killed mid-flight: adopt it as this iteration's unit — finish it to a
  gate and commit it, or revert it by path and say so in `session.log`. Never
  build a second unit on top of it, and never leave it for the next iteration.

## Git

Branch `night/YYYY-MM-DD` where the date is `date +%F` at arm time, cut from `main`. `main` is never written to by the loop. Lifecycle — one branch per day, landed by the next session, fast-forward only — is `CLAUDE.md` Branch Lifecycle; arming on a stale branch is the defect that rule closes.

- One commit per completed unit. One-line message, label only, conventional prefix per `CLAUDE.md` Versioning. No body, no trailer — match the existing log.
- **Hard limit: the description after `type: ` must be ≤100 characters.** The
  global `commit-msg` hook enforces `^(type)(\(scope\))?!?: .{1,100}$` and counts
  bytes, so each `—` costs 3. A rejected message is not a warning: the commit
  never lands, `night.sh` sees no new HEAD, counts the unit idle, and two idle
  units stop the loop. Keep messages short and ASCII; verify with
  `git log --oneline -1` before ending the iteration.
- If a commit is rejected, fix the message and retry — never `--no-verify`, and
  never end the iteration with work uncommitted.
- `wip:` prefix when the unit's gate did not pass; the message names what is unproven.
- Stage explicitly by path. `git add -A` only when the iteration's own edits are the entire diff.
- Never: `push`, `merge`, `rebase`, `reset`, `commit --amend`, `checkout`/`restore` over uncommitted edits, force anything, or touch `reference/`.
- Never commit a file the iteration did not write, except in the baseline commit made at arm time.
- The loop never lands its own branch: it commits, leaves the branch, and stops. Landing is the next session's first act (`CLAUDE.md` Branch Lifecycle), and pushing is always the user's.

## Standing bars

- **Professional tool, not a hobbyist toy.** Valoric is the tool people arrive at, never the one they outgrow. Anything that reads as something to play with before moving to a real tool has failed the bar. "It's early" is not a defense — the bar applies to whatever exists tonight.
- **Face Law is unchanged and binding** (`CLAUDE.md`). No visual gate may be marked passed by the loop; the face is judged by the user looking at it.
- **No creative decision is settled by the loop.** GUI shape, product form, and anything requiring a `DECISIONS.md` promotion stay `proposed` and land in `state.json.next` for the user.

## Stop conditions

Stop the loop and leave the branch when any holds:

- `state.json.blocked` is true.
- Every remaining item in `next` is owned by USER.
- The same unit fails its gate twice in consecutive iterations — record the failure, do not attempt a third.
- A unit would require a creative or one-way-door decision.
