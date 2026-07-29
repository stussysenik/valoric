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

## Product Bar

Valoric is the professional destination tool, not a toy or scaffold. The shortest
shipping path is still held to the Face Law: displayed means ready, space is
conserved, chrome is dense and neutral, and every visible control works.
