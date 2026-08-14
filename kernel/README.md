# kernel/ — the durable kernel (IR · ledger · fold · canonical · emit · scale · corpus)

OWNS:
The typed IR, the pure fold, canonical byte-stable JSON, the closed scale, the
target registry, and the data corpus. `state = fold(ledger)`; the IR is the single
source, the graph a rendering. `kernel/ir/Ir.hx` (`NodeKind`, `ActionData`, `App`,
`Cell`, `Node`, `Ty`, `Expr`, `Fn`, `Role`, `Gate`, `Refusal`, `Parsed`),
`kernel/ir/Lisp.hx` (`print`, `read`), `kernel/ir/Sect.hx` (`rank`, `weld`),
`kernel/ir/Ser.hx` (`serializeApp`), `kernel/ir/Repair.hx` (`tryProposal`,
`readModel`, `start`, `step`, `take`, `halt`), `kernel/ir/Parse.hx`;
`kernel/ledger/Ledger.hx` (`fold`, `state`, `vhash`, `commit`, `loadVersions`,
`saveVersion`, `loadHead`, `saveHead`); `kernel/canonical/Canonical.hx`
(`serialize`, `parse`, `compareUtf8`), `kernel/canonical/JsonValue.hx` (+ the
`Json*` family); `kernel/scale/Scale.hx` (`ColorRole`, `Paint`, `TypeStep`,
`Style`, `Prop`); `kernel/emit/Emit.hx` (`app` — the one exhaustive walk),
`kernel/emit/Registry.hx` (`registry`/`find`/`skins`/`ships`),
`kernel/emit/Target.hx` (one method per `NodeKind`/`ActionData` constructor),
plus `targets/` (`Html`/`Next`/`React`/`Svelte`/`Vue`/`Web`), `skins/`,
`ships/`; `kernel/eval/` (`Eval`, `Morph`, `Site`, `Web`); `kernel/events/`
(`Event`, `Events`, `Writer`); `kernel/ops/Ops.hx` (`applyOp`); and
`kernel/corpus/` (JSON archetypes + `PROVENANCE.md` + `sect/`).

REFUSES:
- `kernel/canonical` refuses a float (`parseNumber`: "float unrepresentable in
  ledger v0") — the ledger is integer-only. `ds/tokens.json` is held to
  `ds.Canon`, which admits floats; it is not this one.
- `Emit` stays exhaustive with no default branch — a `NodeKind`/`ActionData`
  constructor added to the grammar breaks `Emit.hx` at compile time; that is the
  difference between a compiler and a generator.
- The lexicon stays closed: `NodeKind` nine constructors, `ActionData` seven,
  `Fn` the closed λ set; none is widened without a decision.
- No kernel module reads a wall clock, timer, or frame counter (grep-proven in
  `verify_ircore.sh`); time is a value the document names (`App.clock`), never a
  service the runtime owns.
- A corrupt canonical line is refused by name with a byte offset; only a torn
  tail is dropped.

INTERFACE:
Neighbors import `kernel.ir` types: `Ir.NodeKind`, `Ir.ActionData`, `Ir.App`,
`Ir.Gate`, `Ir.Refusal`, `Ir.Parsed`. From `kernel.ledger`: `Ledger.fold`,
`Ledger.state`, `Ledger.vhash`, `Ledger.commit`. From `kernel.canonical`:
`Canonical.serialize`, `Canonical.parse`. From `kernel.ir`: `Ser.serializeApp`,
`Lisp.print`, `Sect.weld`, `Repair.tryProposal`/`readModel`. From
`kernel.emit`: `Emit.app`, `Registry.registry`/`find`/`skins`/`ships`. The
evaluator seam is `kernel.eval.Web` (`bin/kernel.js`), embedded as `kernelrt`.
The one IR-mutation entry is `kernel.ops.Ops.applyOp`; the one ledger writer is
`Ledger.commit`/`saveVersion` (sealed in `ui/Hist.hx` at the surface).

DONE-LIST:
No single `kernel/verify.sh`; kernel is gated by its subsystem scripts:
- `kernel/verify_m10.sh` — canonical/events/ops/fold/dag + fold perf + js parity.
- `kernel/verify_ircore.sh` — ir types, serialize, parse, repair, weld, eval,
  site; web-seam parity (interp vs cpp); dual-target byte parity; pulse perf
  with slowpulse ablation; single-write-path grep; no wall-clock read.
- `kernel/verify_emit.sh` — target registry, walk, React/Next/Svelte/Vue, the
  exhaustiveness negative (`tests.neg.NegTarget`).
- `kernel/verify_corpus.sh` — round-trip + every document names its provenance.
- `kernel/verify_scale.sh` — negative compile (int/hex/null/arith) + scale rules.
- `kernel/verify_range.sh` — style algebra, modes, round-trip.
- `kernel/verify_golem.sh` — proposer seam offline; provider-kind exhaustiveness.
- `kernel/verify_morph.sh` — survival policy, one `survive()` definition.
- Fast logic proof anytime: `haxe -cp kernel --main tests.TestIr --interp`
  (~0.1s). Root `verify.sh` runs the above as the kernel gates.
- `NOT PROVEN`: the live provider (`kernel/golem/run.sh` is opt-in, outside any
  gate); js pulse latency under a real browser loop; exhaustiveness under future
  enum growth; the emitted collection JS is asserted over source text, never
  executed (named in `verify_ircore.sh`).
