# Tasks: ir-core

> **Language: Nim — PROVISIONAL ON D1 (contested); laws are language-independent.**

MATLAB law: one step → compile → run its test → inspect → next. Never commit
or stage. Requires `kernel/canonical.nim` (m10-event-ledger task 1) present.
If the spec is ambiguous, write the question to
`openspec/changes/ir-core/NOTES.md` and stop that task — never improvise.

- [ ] 1. `kernel/ir.nim` — the type block exactly as the spec's public
      surface: ids, closed enums, `Val`/`Cell`, `Fn`+`sig`, `Slot`+`slotTy`,
      `Edge`, `Action`, `Node`, `App`, `Refusal`/`Parsed`/`Repaired`,
      `Proposer`. Test: `not compiles` negatives (node-id as edge src, float
      field), deep-copy law, `sig`/`slotTy` totality.
- [ ] 2. `serializeApp` over `kernel/canonical.nim` with the exact key shapes;
      commit golden fixture `kernel/tests/golden/counter.json` (the counter
      app). Test: fixture serialization byte-stable across two runs.
- [ ] 3. `parseApp` gate 1 (shape): strict keys, enums, id charset, integers
      only. Test: unknown-key, missing-key, wrong-type, float, bad-id — each
      asserting the exact rendered `path: msg` string.
- [ ] 4. `parseApp` gate 2 (graph): unique ids, resolved refs, `init` vs `ty`,
      edge typing, one-writer-per-slot, input-cell `str`, action ty, `v == 0`.
      Test: every gate-2 refusal scenario + round-trip property (≥1000
      generated apps, byte identity both directions).
- [ ] 5. `parseWithRepair` + deterministic stub proposers. Test: 0-, 1-,
      2-attempt success, identical-bytes early stop, exhaustion trail of 3.
- [ ] 6. `kernel/eval.nim` — `Rt`, `init` (topo order + genesis pulse),
      `cellVal`/`slotVal`, `pulse`. Test: diamond glitch-freedom with edge
      counter, snapshot independence, mismatched-write refusal.
- [ ] 7. `press`/`edit`/`renderView`. Test: counter scenario (3 presses ⇒
      `3`), toggle and set actions, edit-through-input, wrong-kind refusal,
      render determinism.
- [ ] 8. Perf harness (synthetic 256/1024/2048 app; p99 ≤5ms native, js
      printed) + golden 20-step trace; `nim js` byte parity on serialize,
      refusals, trace. Write `kernel/verify_ircore.sh`, source it from root
      `verify.sh`. Run the full gate from a clean shell; paste output —
      including every `NOT PROVEN:` line — into NOTES.md.
