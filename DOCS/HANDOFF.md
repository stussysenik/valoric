# Handoff — machine migration

State of the factory at 2026-07-27T13:50+0200, written so the next machine
resumes from disk with nothing carried in a head or a conversation.

## 1 · Where the work stands

Branch `night/2026-07-27`, 19 commits ahead of `main`. `main` is untouched at
`9dbe29f`; nothing was pushed or merged. Merging remains the user's act.

The unattended run produced **12 committed units**, `db0cf9f` → `e1ac2bc`,
closing `workspace` sections 2, 3 and 4.1–4.3:

| unit | commit | task |
|---|---|---|
| 1 | `db0cf9f` | 2.1 rail gate |
| 2 | `cc6b5e5` | 2.2 rail icons |
| 3 | `b781b15` | 2.3 per-page toolbars |
| 4 | `5315a3c` | 2.4 panel half-height |
| 5 | `6d462ec` | 3.1 layers |
| 6 | `5382d8f` | 3.2 device frame |
| 7 | `ba51a74` | 3.3 device preset |
| 8 | `c0dca35` | 3.4 insert verb |
| 9 | `0d1df01` | 3.5 inspector |
| 10 | `eb14b6c` | 4.1 logic palette |
| 11 | `63c087e` | 4.2 logic node graph |
| 12 | `e1ac2bc` | 4.3 logic preview frame |

Every unit carries its own gate record in `tasks/session.log` and
`tasks/state.json`. Next task is `workspace` 4.4, in file order from
`openspec/changes/workspace/tasks.md`.

Untouched and still the user's: `canvas` task 10, the D24 scan test, and every
face judgment. No face has been self-certified.

## 2 · Why the night ended early

The run did not crash and the loop did not misbehave — 12 units executed the
full read → work → record → commit cycle. Throughput failed, once:

- Units 1–11 closed in 6–11 minutes each, 04:02–05:32 local.
- Unit 12 opened at 05:32 and did not close until 13:49 — **8h17m**, of which a
  single unbroken gap of 8h07m sits between two consecutive transcript entries
  (`03:37:45Z` → `11:44:26Z`), with the process alive on 6.34s of CPU.
- The unit resumed by itself and committed correctly. Nothing was lost.

Attribution: the process was parked waiting on the API, not computing (0.7 — the
gap, the flat CPU and the clean self-resume are consistent with a usage-window
wait; no explicit limit string survives in the transcript, so this is inference).

**The defect is in the runner, not the wait.** `night.sh` regained control only
when `claude -p` exited, so it had no clock of its own: a unit parked on backoff
and a unit doing eight hours of work are the same observation. The runner
reported healthy for eight hours while nothing advanced.

Fixed in `tasks/night.sh`: the unit now runs in the background under a
`MAX_MIN` wall clock (default 25, ~3× the observed unit time). At the wall the
unit and its children are killed and the next unit starts fresh — context lives
on disk, so a killed unit costs only its own turn. A stall is counted apart from
a failure and apart from an idle unit; three consecutive stalls stop the run,
because at that point the wait is upstream and no unit can proceed.

Consequence to keep true: a killed unit can leave a dirty tree. The next unit
finishes or reverts that work as its own unit — recorded in `tasks/loop.md`.

## 3 · Watch window (zellij, by default)

`tasks/night.kdl` is the layout: runner log, `status.sh` board, and
`main..HEAD` with working-tree status, each refreshing on 60s.

```sh
zellij -s night -n tasks/night.kdl     # start
zellij attach night                    # reattach
```

`-n` is load-bearing. `--layout` together with `--session` means *add a tab to a
session that already exists*; with no session it exits **0** printing
"There is no active session!" — a silent no-op that reads as zellij being
broken. This is what failed on 2026-07-26 and sent the watch window to tmux.

`~/.config/zellij/config.kdl` on this machine was the untouched default dump, so
`show_startup_tips` was on and its welcome screen held the session. Both
`show_startup_tips` and `show_release_notes` are now `false`. **Set these on the
next machine** — they live outside the repo and do not migrate.

## 4 · Toolchain to reproduce (verified on this machine)

| tool | version | note |
|---|---|---|
| Haxe | 4.3.7 | D1: one language to every target |
| hxcpp | 4.3.2 | `haxelib install hxcpp` |
| neko | bundled | haxelib runtime |
| jq | 1.7.1 | `night.sh` reads `state.json` with it |
| bun | 1.3.12 | hosts openspec |
| openspec | `~/.bun/bin/openspec` | **not** `npx openspec` — wrong binary, reports everything failing |
| python3 | 3.13.12 | `ui/tests/audit.py` |
| zellij | 0.44.2 | watch window |
| claude CLI | — | `--max-budget-usd`; there is no `--max-turns` |

`reference/ir-experiment` is a submodule pinned read-only at `b42e915` —
`git submodule update --init` after clone. Never modified.

**Lives outside the repo and does not migrate — set by hand on the next machine:**

| what | where | why it matters |
|---|---|---|
| git hooks | `core.hooksPath` → `~/.config/git/hooks` (`commit-msg`, `pre-commit`, `pre-push`, 442 lines) | `commit-msg` enforces the ≤100-char rule that decides whether a unit's commit lands at all; `pre-commit` checks secrets, debug code, file size, line endings, trailing whitespace. **Copy the directory by hand.** Vendoring it into the repo was tried and reverted: the scanner's own pattern list spells out the credential keywords it hunts for, so a tracked copy fails its own check and permanently blocks any commit touching it. These are user-global dotfiles, not project code |
| zellij config | `~/.config/zellij/config.kdl` | `show_startup_tips` / `show_release_notes` must be `false` or the welcome screen holds the session |
| user CLAUDE.md | `~/CLAUDE.md` | the global working agreement; the repo `CLAUDE.md` wins where they disagree but does not replace it |
| openspec | `~/.bun/bin/openspec` | `bun add -g @fission-ai/openspec` |

Repo-local and therefore safe: `.claude/settings.json` (D14 chrome-devtools
`permissions.ask` enforcement) and `.claude/skills/` are both tracked.

## 5 · Resume on the next machine

```sh
git clone <repo> && cd valoric
git submodule update --init
git checkout night/2026-07-27          # or merge to main first — user's call
cat tasks/state.json                   # wave, next, blocked, carry
./status.sh                            # the board
bash tasks/dispatcher.sh               # next action
```

Then arm the run — refuses to start outside a `night/*` branch:

```sh
caffeinate -dimsu env MODEL=opus UNITS=40 MAX_USD=8 MAX_MIN=25 tasks/night.sh
```

## 6 · Direction captured 2026-07-27 (user, this session)

Recorded verbatim in intent so it is never re-said. Ledger entry: **D28**.

1. **The build is the compiler, the user infrastructure, and the GUI** over the
   existing software kernel — three organs of one system, not a UI on a library.
2. **Study how positioning interfaces actually work** in the reference tools
   before speccing the editor's layout surface — a scholar pass, not confident
   vibes.
3. **Effect/Temporal-class machinery, in Haxe** — durable execution and typed
   effects for the generation and project loop, re-derived rather than imported
   (D1 admits no FFI seam).
4. **Every project carries a visual preview**, always available.
5. **Generate and expand an idea at any point** in a project.
6. **Determinism at two grains**: change *one line*, and change *larger blocks
   of code*, with the same predictability. Prompts are considered solved; what
   is wanted is behaviour that does not roll dice.
7. **v0 and its class lean too far into probability.** A zod-shaped schema
   constrains output but does not decide meaning. This restates the Determinism
   Principle at the product surface: generation proposes, the grammar disposes.
8. **User data and infrastructure are in scope** eventually, and by the
   chargeable-from-day-one law the seams are designed in from the first commit.
9. **Single user, local, ourselves first** — but the system must hold **access
   to the code of every project** it manages.
10. **This is dogfooding**: the factory loop is itself the product's proof, so a
    stalled night is a product defect, not an ops annoyance.
11. **Zellij by default**, not tmux.

Open question this raises and does not answer: items 3–7 describe an organ that
no current change owns — `editor` covers direct manipulation, `golem` covers the
proposer seam, neither covers durable generation over a whole project with
per-project preview. It needs a teacher session and its own change before any
code. No implementation has been started against D28.
