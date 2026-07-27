# Tasks: ir-core

> **Language: Haxe 4.3.x — D1 promoted.** Laws are language-independent.

MATLAB law: one step → compile → run its test → inspect → next. Never commit
or stage. Requires `kernel/canonical/` (m10-event-ledger) present.
If the spec is ambiguous, write the question to
`openspec/changes/kernel/NOTES.md` and stop that task — never improvise.

- [x] 1. `kernel/ir/` — core types exactly as the spec's public surface:
      `NodeId`, `CellId`, closed enums (`Dir`, `SpaceRank`, `Ty`, `Fn`, `Slot`,
      `ActKind`, `NodeKind`, `Gate`), `Val`, `Cell`, `EdgeData`, `Node`, `App`,
      `Refusal`, `Parsed`, `Repaired`, `Proposer`, `Rt`, `Stepped`. Test:
      exhaustive-switch assertions, deep-copy law, `sig`/`slotTy` totality.
- [x] 2. `serializeApp` over `kernel.canonical.Canonical` with the exact key
      shapes; commit golden fixture `kernel/tests/golden/counter.json`
      (the counter app). Test: fixture serialization byte-stable across two runs.
- [x] 3. `parseApp` gate 1 (shape): strict keys, enums, id charset, integers
      only. Test: unknown-key, missing-key, wrong-type, float, bad-id — each
      asserting the exact rendered `path: msg` string.
- [x] 4. `parseApp` gate 2 (graph): unique ids, resolved refs, `init` vs `ty`,
      edge typing, one-writer-per-slot, input-cell `str`, action ty, `v == 0`.
      Test: every gate-2 refusal scenario + round-trip property (≥1000
      generated apps, byte identity both directions).
- [x] 5. `parseWithRepair` + deterministic stub proposers. Test: 0-, 1-,
      2-attempt success, identical-bytes early stop, exhaustion trail of 3.
- [x] 6. `kernel/eval/` — `Rt`, `init` (topo order + genesis pulse),
      `cellVal`/`slotVal`, `pulse`. Test: diamond glitch-freedom with edge
      counter, snapshot independence, mismatched-write refusal.
- [x] 7. `press`/`edit`/`renderView`. Test: counter scenario (3 presses ⇒
      `3`), toggle and set actions, edit-through-input, wrong-kind refusal,
      render determinism.
- [x] 8. Perf harness (synthetic 256/1024/2048 app; p99 ≤5ms native, js
      printed) + golden 20-step trace; Haxe JS byte parity on serialize,
      refusals, trace. Write `kernel/verify_ircore.sh`, source it from root
      `verify.sh`. Run the full gate from a clean shell; paste output —
      including every `NOT PROVEN:` line — into NOTES.md.
