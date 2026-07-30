# Valoric Agent Entry

This repo runs as an autonomous software factory. Read these files before acting:

1. `DOCS/VALORIC.mdx` — live thesis, canon, roadmap, falsifiers, open gates.
2. `CLAUDE.md` — local working law. If it conflicts with another repo file, it wins.
3. `DOCS/FACTORY.md` — factory mechanism: roles, records, queue, gates, sittings.
4. `tasks/state.json`, then `tasks/dispatcher.sh`, then `status.sh`.

For UI or design work, check for a local `DESIGN.md` first. If absent, use
`/Users/s3nik/.gemini/DESIGN.md`; if neither exists, stop and report the missing
contract before relying on design assumptions.

## Factory Rules

- Work from disk, not chat. Anything load-bearing must be written to its register
  the same session.
- Keep roles separate: scholar writes readings, teacher writes one spec, student
  implements one approved spec, user reviews visual gates and promotes decisions.
- `tasks/state.json.next` is for agent-workable units only. User-only work belongs
  in `parked` by sitting: `DEVICE`, `REVIEW`, `DECIDE`, or `SCHOLAR`.
- No visual gate is self-certified. Build and serve the surface, then hand it to
  the user.
- During feature work, run the narrow subsystem gate. Run root `verify.sh` only at
  the finished-unit boundary because it can launch the macOS app.
- Preserve user work. Do not reset, stash, or revert unrelated changes.

## Kintsugi Learning (adopted 2026-07-30)

Valoric learns from every mistake. The philosophy is kintsugi — golden repair:

1. **The loss function is automatic.** Every gate refusal (parse fail, type error,
   cycle detection) is a labelled data point. No human labelling, no hand-curated
   dataset. The corpus of accept/reject pairs IS the training signal.

2. **Failures are visible and beautiful.** Every refusal is shown in the UI,
   logged with its path and reason, and fed back into the proposer. The repair
   is part of the object's history, not hidden.

3. **Condensing.** The system starts verbose (200k token budget) and learns to be
   efficient (150k, then 100k). Each cycle: shorter prompt, fewer repairs, same
   quality. The learning logs capture what was cut and why.

4. **The loop is the product.** Generation → Gate → Refusal → Repair → Accept.
   The user sees every step. The ledger records every attempt. The kintsugi
   (golden seam) of each repair is visible in the version DAG.

5. **Better from use.** Every session makes the system more correct. The gates
   and the corpus are the only curriculum — no fine-tuning, no hand-picked
   examples. The model learns what the grammar enforces by having its mistakes
   refused.

## Product Bar

Valoric is the professional destination tool, not a toy or scaffold. The shortest
shipping path is still held to the Face Law: displayed means ready, space is
conserved, chrome is dense and neutral, and every visible control works.
