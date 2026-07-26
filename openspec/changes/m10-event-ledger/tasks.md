# Tasks: m10-event-ledger

MATLAB law: one step → compile → run its test → inspect → next. Never commit
or stage. If the spec is ambiguous, write the question to
`openspec/changes/m10-event-ledger/NOTES.md` and stop that task — never
improvise around it.

- [ ] 1. `kernel/canonical.nim` — canonical JSON value type (integers only),
      serializer, parser with path-qualified refusals. Test: property
      round-trip byte identity (≥1000 cases), float refusal.
- [ ] 2. `kernel/events.nim` — `Event` variant, `append`, JSONL reader with
      torn-tail skip. Test: uniform writer path, torn-file scenario.
- [ ] 3. `kernel/ops.nim` — `Op`, patch primitives, `applyOp`, `invert`,
      op id hashing. Test: invertibility property, id stability.
- [ ] 4. `kernel/ops.nim` — `coalesce`. Test: determinism, the 14-keystroke
      scenario, every boundary rule (mark/writer/kind/path/gap).
- [ ] 5. `kernel/ledger.nim` — `fold`, immutable snapshots with structural
      sharing. Test: fold determinism, sharing check (unchanged subtree is
      the same reference).
- [ ] 6. `kernel/ledger.nim` — version DAG, HEAD, commit, `state(v)`. Test:
      branch-emergence scenario, replay-from-genesis.
- [ ] 7. Golden log + 60Hz synthetic capacity check (`nim c -d:release`).
- [ ] 8. `nim js` target: golden log parity, byte-identical canonical state.
      Write `kernel/verify_m10.sh` + root `verify.sh` (this change owns the
      root script; it sources `kernel/verify_m10.sh` and `ds/verify_ds.sh` if
      present). Write `kernel/LEDGER-FORMAT.md`. Run full gate from a clean
      shell; paste gate output (including `NOT PROVEN:` lines) into NOTES.md.
