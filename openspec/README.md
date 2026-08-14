# openspec/ — the change-spec registry (changes · specs · archive)

OWNS:
The machine-readable change registry that drives every spec-gated mutation.
`openspec/config.yaml` (the registry config), `openspec/changes/` (the live
changes — `archive`, `auth-sync`, `body`, `canvas`, `clock`, `console`, `data`,
`edit`, `emit`, `expr`, `face`, `golem`, `graft`, `grain`, `intake`, `justify`,
`kernel`, `ledger`, `mac`, `morph`, `nav`, `palette`, `place`, `proof`,
`range`, `scale`, `sect`, `ship`, `studio`, `summon`, `swap`, `tile`,
`workspace`), and `openspec/specs/` (the specs — `fractional-index`,
`gesture-undo`, `golem-proposer`, `golem-seam`, `overlay-canvas`,
`property-edit`, `selection`). A change names its falsifier; a spec names the
gate that would flip it.

REFUSES:
- Will not land a change without a named falsifier — a change that cannot name
  its gate is `proposed`, not `done`.
- Will not let prose stand as proof — a spec is a gate, not a sentence.

INTERFACE:
Every other car-part is a consumer: a change under `openspec/changes/kernel`
gates a `kernel/` edit; a change under `openspec/changes/ui` gates a `ui/`
edit. The change id is the correlation id that ties intent to the diff.

DONE-LIST:
Ungated at the folder level:
- `openspec/` has no `openspec/verify.sh` — this folder is the spec registry,
  not code with a mechanical pass/fail. Its "gate" is whether each named
  falsifier's script exits 0.
- `NOT PROVEN`: the folder itself — correctness is the responsibility of each
  car-part's own gate (a `kernel`-change is proven by `kernel/verify_*.sh`, a
  `ui`-change by `ui/verify_*.sh`). This folder only records the contract; it
  does not execute it.
