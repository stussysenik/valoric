# Spec: target-emit

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`kernel/ir/Ir.hx`
> for `App`, `NodeKind`, `ActionData`, `Cell`, `Edge`; `kernel/ir/Ser.hx` for
> canonical bytes; `kernel/eval/Site.hx` as the reference walk).

One document, many stacks. The IR is where the app lives; a target is a
rendering of it, in the same sense that the canvas and the served page are
renderings. Nothing about a target may reach back into the grammar — an
emitter that wants a new node kind has misread the document, and the compiler
says so.

Module layout: `kernel/emit/Target.hx` (the interface and the registry),
`kernel/emit/Emit.hx` (the single walk), `kernel/emit/targets/React.hx`,
`Svelte.hx`, `Vue.hx`.

## ADDED Requirements

### Requirement: A target is a registry entry, never a branch
`kernel/emit/Target.hx` SHALL define one interface every target implements and
one registry mapping a target's name to its implementation. `Emit` SHALL reach
a target only through that interface, so no `switch` on target name exists
anywhere in the walk. Adding a fifth target SHALL touch exactly one line of the
registry and one new file under `targets/`, and no existing target file.

#### Scenario: A dummy target compiles without touching the walk
- **GIVEN** a new file `kernel/emit/targets/Dummy.hx` implementing the interface
- **WHEN** it is added to the registry
- **THEN** the project compiles and `Emit` emits it, with `Emit.hx` and every
  other target file byte-unchanged, asserted by the gate

#### Scenario: The walk holds no target name
- **GIVEN** `kernel/emit/Emit.hx`
- **THEN** a grep for each registered target's name returns zero hits in that file

### Requirement: The walk is exhaustive, so a gap is a compile error
`Emit` SHALL match `NodeKind` and `ActionData` without a default branch, and the
target interface SHALL carry one method per constructor of each. A target that
does not render a constructor SHALL fail to compile. This is the property that
separates a compiler from a code generator: an unhandled case cannot reach a
user as silently missing behaviour.

#### Scenario: Removing a constructor's method fails the build
- **GIVEN** `React.hx` with its `NEach` rendering deleted
- **WHEN** the project is compiled
- **THEN** compilation fails naming `NEach`, and the gate asserts a non-zero exit

#### Scenario: Every kind of the golden documents is emitted by every target
- **GIVEN** `kernel/tests/golden/counter.json` and the kitchen-sink document
- **WHEN** each registered target emits each document
- **THEN** every `NodeKind` present in the document appears in the output, and
  no output contains an empty or placeholder element

### Requirement: Emission is deterministic and byte-stable
Emitting the same `App` twice with the same target SHALL produce identical
bytes, in the manner `Ser` already guarantees for the document. Output SHALL
NOT contain a timestamp, a random identifier, an absolute path, or any value
not derived from the document.

#### Scenario: Two emissions of one document are byte-identical
- **GIVEN** any golden document and any registered target
- **WHEN** it is emitted twice in one process and once in a second process
- **THEN** all three outputs are byte-identical

#### Scenario: Emitted output is golden
- **GIVEN** the golden documents and the three targets
- **THEN** each output equals its committed golden file byte for byte, and a
  changed emitter fails the gate by name

### Requirement: The emitted state shape is derived from the cell list
For each `Cell` in the document, the emitted project SHALL declare exactly one
unit of the target's state primitive, named by the cell's id and typed by the
cell's `ty`. A derived cell (one carrying `from`) SHALL be emitted as the
target's computed/derived construct and SHALL NOT be assignable in the emitted
code, matching the evaluator's write refusal. No state SHALL exist in the output
that does not correspond to a cell.

#### Scenario: Cells and state units correspond one to one
- **GIVEN** a document with four cells, one of them derived
- **WHEN** it is emitted as React
- **THEN** the output declares three `useState` units and one derived value, and
  the gate asserts the count and the names against the document's cell list

#### Scenario: A derived cell is not writable in the output
- **GIVEN** a document with a derived cell `total`
- **WHEN** it is emitted by any target
- **THEN** no setter for `total` appears in the output

### Requirement: Next is a layout over React, not a second walk
The `next` target SHALL reuse the React target's element and action renderings
without redefining them, adding only the project layout — the route file's
location, the client directive, and the config the framework requires.

#### Scenario: Next reuses React's renderings
- **GIVEN** `kernel/emit/targets/Next.hx`
- **THEN** it delegates every `NodeKind` and `ActionData` rendering to the React
  target, asserted by the gate as zero duplicated element strings between the
  two files

### Requirement: The picker offers only what the registry carries
Any surface that offers a stack choice SHALL derive its options from the target
registry, never from a written list. A target that is not registered SHALL NOT
appear, and a target that appears SHALL emit when chosen (D44).

#### Scenario: The offered targets equal the registry
- **GIVEN** the stack picker on a served or workbench surface
- **THEN** its option values equal the registry's names in registry order, and
  removing a registry entry removes the option without editing the surface

## Not in this change

- **Flutter.** A retained widget tree with explicit paint is a second class of
  emitter (D88 sequences it last); it does not ride in on this walk.
- **Ingestion.** D79's inbound half is a separate seam through `golem`.
- **Browser-run behavioural parity.** The emitted app running under a headless
  browser is not gated here. It is the owner's visual review, and no artifact
  in this change may claim it.
