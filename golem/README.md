# golem/ — the proposer shell (Gen · Score · offline strategy)

OWNS:
The interactive proposer and its scorecard, sharing one core with the offline
seam. `golem/Golem.hx` (`shots`, `make`, `pick`, `Msg`, `Picked`),
`golem/Gen.hx` (entry — one prompt to one document on stdout or a path,
`haxe -cp . --main golem.Gen --interp -- "<prompt>" [out.json]`), and
`golem/Score.hx` (the scorecard — 10 fixed prompts through create + bounded
repair, pass rate vs. a 7/10 bar, copy-detection against the few-shot examples;
skips with exit 0 when no key is set). `golem/tests/TestGolem.hx` proves the
strategy pure and keyless. The provider wire it consumes lives in
`kernel/golem/` (`Golem.hx`, `Provider.hx`, `Wire.hx`).

REFUSES:
- Will not bill an unrepresentable — `Repair` bounds the loop (at most 2
  invocations, identical-bytes stop) and returns the refusal trail, so a failed
  generation is data, not a thrown exception.
- Will not open a socket inside a gate — every leg replays a recorded
  transcript; nothing here needs a key or a network. The live provider is
  `kernel/golem/run.sh`, opt-in and deliberately outside `verify.sh`.
- Will not let a proposal pass that merely returns a few-shot example verbatim —
  `Score` catches it by string equality and fails.
- A vocabulary word must appear as a word, not a substring (the substring match
  went vacuous once and was hardened).

INTERFACE:
Neighbors call `golem.Golem.make`/`shots`/`pick`; run `golem.Gen` and
`golem.Score` as Haxe tools. The proposer drives `kernel.ir.Repair.tryProposal`,
so every proposed change faces the same two gates (`G1Shape`, `G2Graph`) as a
hand-typed document. The scorecard's pass-rate line is the honest answer to
"is generation reliable."

DONE-LIST:
Mechanically proven, with gates:
- `golem/verify_golem.sh` — strategy pure offline (`haxe -cp kernel -cp . -cp
  golem --main tests.TestGolem --interp`, key unset); the vocabulary gate can
  fail (a doctored grammar missing a row is refused by name, the tracked file
  byte-identical before/after); the scorecard skips cleanly with no key.
- Fast logic proof: `haxe -cp kernel -cp . -cp golem --main golem.tests.TestGolem
  --interp` (~0.1s).
- `NOT PROVEN`: the live provider — one real request is `kernel/golem/run.sh`,
  opt-in, outside any gate, so no gate has ever spoken to a provider; whether an
  accepted document is useful (the scorecard proves validity, not utility).
