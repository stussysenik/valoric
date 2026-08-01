# Spec: sect-corpus — the part-sized archetype

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`),
> `emit`. Touches `kernel/corpus/sect/*.json`, `kernel/corpus/PROVENANCE.md`,
> `kernel/tests/Parity.hx`, `kernel/verify_corpus.sh`.

A section is a document. It carries `cells`, `edges`, `root` and `v` like every
other entry in the corpus, and its root is one `NStack`. Nothing in the kernel
learns the word "section": the only change to code is that the one corpus read
descends one level, and the only change to the register is a second table.

This is the cheap reading of D108 taken at its word — the part-sized creation
needed no kernel surface, so it gets none. A section that cannot be expressed
without a new `NodeKind` is a **stop and report**, not a widening.

## ADDED Requirements

### Requirement: A section is a valid document with a stack at its root
Each file in `kernel/corpus/sect/` SHALL parse through `Ir.parse` to `PApp`,
SHALL have `root.k == "stack"`, and SHALL be reachable by every gate that reads
the corpus today — round-tripped in `parity.txt`, page-counted by
`tests.TestCorpus`, emitted to every row of `Target.registry()` by
`tests.Emitted`. A section SHALL NOT declare `NScreen`: a part of a page is not
a router.

#### Scenario: A section round-trips byte-identically
- **GIVEN** `kernel/corpus/sect/hero.json`
- **WHEN** it is parsed and serialized through `Ser.serializeApp`
- **THEN** the output is byte-identical to the file, on both the C++ and JS targets

#### Scenario: A section emits to every registered target
- **GIVEN** the section set and `Target.registry()`
- **WHEN** `tests.Emitted` runs
- **THEN** each section produces one unit per target with no refusal

#### Scenario: A section carrying a router is refused
- **GIVEN** a candidate section whose root or kids declare `NScreen`
- **THEN** `kernel/verify_corpus.sh` fails naming the file and the kind

### Requirement: The corpus read descends exactly one level
`tests.Parity.corpus()` SHALL return the `*.json` names in `kernel/corpus/` and
in each of its immediate subdirectories, subdirectory entries named with their
directory prefix (`sect/hero`), sorted as one list by the existing rule so the
order is stated by the code and not inherited from the filesystem. It SHALL NOT
recurse a second level. The three renderings — `Parity`, `tests.Emitted`,
`tests.TestCorpus` — SHALL continue to read only this function; no second list
of section names may exist anywhere in the tree.

#### Scenario: One read serves three fixtures
- **GIVEN** a new file dropped into `kernel/corpus/sect/`
- **WHEN** the three fixtures run with no other edit
- **THEN** all three cover it, and the parity golden changes in exactly one place

#### Scenario: Order is byte-stable across targets
- **GIVEN** the corpus read on C++ and on JS
- **THEN** the returned lists are identical element for element

#### Scenario: A second level is not read
- **GIVEN** a `*.json` placed two directories below `kernel/corpus/`
- **THEN** it does not appear in `corpus()` and the gate fails for want of a provenance row

### Requirement: Every section names its provenance
`kernel/corpus/PROVENANCE.md` SHALL carry a second table whose rows are the
sections, each stating the **structural claim** — what parts a page has when it
has this section — and the source it was distilled from: observable
convention, a published standard, or our own accepted output. `kernel/verify_corpus.sh`
SHALL assert a row exists for every `*.json` under `kernel/corpus/`, including
the subdirectory, and SHALL fail naming the file when one is missing.

#### Scenario: A section without a row does not ship
- **GIVEN** a section file with no row in `PROVENANCE.md`
- **WHEN** `kernel/verify_corpus.sh` runs
- **THEN** it exits non-zero naming that file

#### Scenario: Two sections differing only in copy are one section
- **GIVEN** a candidate section whose node tree matches an existing section and differs only in `content` strings
- **THEN** it is refused at review as a parameter change, not admitted as a second archetype

### Requirement: The section set is black and white by construction
Every style role in a section document SHALL resolve to an achromatic token
(`ink-*`, `paper-*`) and the typed space and step scales. No section SHALL name
a chromatic role. A wireframe is therefore what a fresh page looks like because
that is what the archetypes say, and colour arrives by writing a parameter
(D127), never by switching a mode.

#### Scenario: A chromatic role in a section is refused
- **GIVEN** a section document naming a crayon role in any `style`
- **WHEN** `kernel/verify_corpus.sh` runs
- **THEN** it exits non-zero naming the file and the role

#### Scenario: There is no wireframe toggle
- **GIVEN** the shell command registry
- **THEN** no command, flag or mode exists whose meaning is "wireframe"
