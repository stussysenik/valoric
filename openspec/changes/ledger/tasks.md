# Tasks: m10-event-ledger

MATLAB law: one step → compile → run its test → inspect → next. Never commit
or stage. If the spec is ambiguous, write the question to
`openspec/changes/ledger/NOTES.md` and stop that task — never
improvise around it.

- [x] 1. `kernel/canonical/` — canonical JSON value type (integers only),
      serializer, parser with path-qualified refusals. Test: property
      round-trip byte identity (≥1000 cases), float refusal.
- [x] 2. `kernel/events/` — `Event` variant, `append`, JSONL reader with
      torn-tail skip. Test: uniform writer path, torn-file scenario.
- [x] 3. `kernel/ops/` — `Op`, patch primitives, `applyOp`, `invert`,
      op id hashing. Test: invertibility property, id stability.
- [x] 4. `kernel/ops/` — `coalesce`. Test: determinism, the 14-keystroke
      scenario, every boundary rule (mark/writer/kind/path/gap).
- [x] 5. `kernel/ledger/` — `fold`, immutable snapshots with structural
      sharing. Test: fold determinism, sharing check (unchanged subtree is
      the same reference).
- [x] 6. `kernel/ledger/` — version DAG, HEAD, commit, `state(v)`. Test:
      branch-emergence scenario, replay-from-genesis.
- [x] 7. Golden log + 60Hz synthetic capacity check (`haxe cpp -D release`).
- [x] 8. Haxe JS target: golden log parity, byte-identical canonical state.
      Write `kernel/verify_m10.sh` + root `verify.sh` (this change owns the
      root script; it sources `kernel/verify_m10.sh` and `ds/verify_ds.sh` if
      present). Write `kernel/LEDGER-FORMAT.md`. Run full gate from a clean
      shell; paste gate output (including `NOT PROVEN:` lines) into NOTES.md.
- [x] 9. **Version names become hashes.** `kernel/ledger/Ledger.hx`: `commit`
      names the version by the recipe (`sha256(canonical({ops, parents,
      v: ""}))`) instead of `"v" + versions.length`; the `name` parameter goes,
      since a derived name has no caller to choose it. Regenerate the golden
      ledger hash-named. Delete `sync/Store.vhash`'s local definition and read
      the kernel's. Test: the name equals the recomputed hash, no version
      matches `^v[0-9]+$`, a tampered `ops` list is refused naming `v`, two
      commits of the same history from genesis are byte-identical, and
      `ship`'s round-trip gate pushes a `Ledger.commit`-written ledger without
      a `hash mismatch` refusal. Red/green: the pre-fix tree must fail the
      last of these.
