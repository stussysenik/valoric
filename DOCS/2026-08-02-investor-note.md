# Investor's Note — 2026-08-02

*Written by Claude at user direction. Additive to [2026-07-27-investor-note.md](2026-07-27-investor-note.md) — that note is not edited, it is superseded line by line below with ~~strikethrough~~ where a figure moved. Every number here was printed by a gate this week; none is projected. Falsifiers in VALORIC.mdx §11 still apply to every claim.*

## The one-line change since 2026-07-27

The thesis stopped being an argument about architecture and became a **build line**: one typed application document now compiles through `Emit.project(app, target, skin, ship)` into **5 frontend frameworks × 3 styling strategies × 2 hosting shapes**, and every one of those outputs is byte-compared against a golden on every run. The claim "a frontend stack is a compilation target, not a language we are written in" is now a table of rows, not a sentence.

## Verified this week (printed, not asserted)

| Fact | Number | Gate |
|---|---|---|
| Shipped projects per gate run | 125 projects · 125 manifests · 275 units · no 404 | `kernel/verify_emit.sh` exit 0, twice back to back |
| Emit gate breadth | 25 legs / 40 PASS | same |
| Kernel emit units | 122 / 0 fail | `tests.TestEmit` |
| Workbench units | 14004 / 0 fail | `tests.TestShell` |
| Cross-backend parity | `js == cpp` byte-identical | `kernel/verify_ircore.sh` |
| Goldens moved by the new line | 0 of 175 files | `verify_emit` |
| Creations index | 35 creations (21 corpus archetypes, 14 recorded asks) | `tasks/Creations.hx` exit 0 |
| Repo | 54 commits · 261 tasks done / 72 open · 154 recorded sessions | git + `status.sh` |

~~36 commits~~ → **54 commits**. ~~241 kernel assertions~~ → **14004 workbench + 122 emit units**, both zero-fail. First commit 2026-07-26; the whole tree above is **seven days old**.

## What a customer can now watch happen

A person types one sentence — *"a page for a ramen shop"* — and the recorded tape (`kernel/golem/tape/`) holds the ask, the model's proposal, the grammar's verdict, and the resulting application document. That document renders in the workbench, pulses under the kernel's 5ms bound, and ships as a real project directory a host will serve. Fourteen such asks are replayed offline on every gate run, so the loop is a regression test, not a demo. **Three styling strategies compute one identical appearance** over 25 documents / 266 elements — the same page, inline-styled, sheet-styled, or utility-classed, pixel-for-pixel the same, which is the mechanical proof that presentation is a parameter and not a rewrite.

## Negative results, reported because they are the honest rows

- **A shipped project currently serves untokenised.** No registry writes the `:root` token pack into the shipped output, so a served project is clean and correct but wears no theme. Filed as `Q-swap-4`, open, in the gate record — not silently patched.
- **The emit gate was flaky and the flake was real.** A Chrome process still writing its profile made a leg's cleanup fail; run 1 printed all-green and run 2 died at leg 16. Repaired in place; each dump now removes its own profile. A gate that passes intermittently is a gate that was lying.
- **Nothing in the tree reads a shipped manifest's bytes**, so a pruned dependency table would stay green. Known hole, written down, not claimed as covered.

## The operating model, unchanged and now measured

Two-day walls, laws in the .md corpus, agents deriving the rest, spend capped per unit. The session loss function `L = (tokens × attempts) / units_landed_green` is recorded per session: tonight's batch was **3 units at ~95k tokens, 2 attempts** — the second attempt bought the flake fix, which is the correct thing to spend an attempt on. Six units landed on 2026-08-02 alone. Cost per verified kilometre is the only lever we pull; burn rate is not a strategy.

## The 18-month path (2026-07 → 2028-01) — deltas only

**Months 0–2 (Aug–Sep 2026) — the steel thread.** Unchanged in target, sharper in position: the emit line and the creations index are the two pieces the deploy step needed, and both are now in the tree. Remaining before *create → edit → deploy → live URL* is real: the nested project pane (`swap 4.2`), the token pack in shipped output (`Q-swap-4`), and the face's live review, which is still the user's gate and still unpassed. ~~"the workbench respec is the current fight"~~ → **the workbench holds; the fight moved downstream to what gets served.**

**Months 2–6, 6–12, 12–18** — as written 2026-07-27. No milestone has moved; nothing here revises the $40/mo flat, no-credits-ever position or the 1,000-subscriber target.

## The sentence that has not changed

**You cannot be billed for a failure — failures are unrepresentable.** Every week the tree is judged on whether that stayed mechanically true. This week it did, in 125 shipped projects across five frameworks, with zero goldens moved.
