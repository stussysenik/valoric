# Proposal: console (D36 live projection — the line that talks to the running app)

> Decision dependencies: **D36** (proposed 2026-07-27 — live code projection /
> REPL cadence; this change is the first surface of it) · **D38** (proposed —
> command registry, keyboard-first) · **D32** (proposed — state = fold(ledger),
> hypertime) · **D44** (**agreed** — displayed means ready) · **D45**
> (**agreed** — one statechart) · **D40** (**agreed** — everything is a block) ·
> **D52/D53** (proposed — closed sets, greppable lexicon) · **D1** (**agreed** —
> Haxe) · **D14** (**agreed** — the live review is the user's). No dependency is
> `contested`, so the change may proceed to spec; **D36 is not yet promoted, so
> no student session may implement this change until the user promotes it**
> (task 0).
>
> Every structural claim cites `DOCS/READINGS.md` by entry heading. Where no
> distilled entry exists, the claim is listed in Open Questions rather than
> grounded on memory.

## Why

User direction, verbatim (2026-07-27): *"while i'm working on the application
it's good to have a terminal talking to the application itself."*

The workspace today has three ways to change the running application — a
control, a shortcut, a palette entry — and **no way to ask it anything**. Every
value the workspace knows (the selection, a value the document carries, the
frame time, the device) is reachable only by finding the panel that renders it.
That is spatial search where the user asked for recall, and it is the exact
asymmetry the palette reading names: recall of a name is O(1) typing, spatial
search is not (READINGS: *Alfred / Raycast — palette anatomy, typed extension
manifests*).

D36 already names the cadence — a live, instantaneous, read-write projection of
the IR, every edit a ledger op like any canvas edit — and canon 12 already makes
Text a read-write projection. The console is the smallest surface that makes
that cadence real: **one line that speaks the command registry, with arguments,
and answers in values.**

The load-bearing decision is what the console *is not*. It is not a debug hatch
(D44 forbids a surface that exists to be looked at), not a shell (canon 19/20
forbid a second language and a process boundary), and not a second command
implementation (D38 — one registry entry yields the shortcut, the menu item, the
palette entry, the undo record, and now the console line). The console gets zero
new verbs. It gets the verbs that already exist, plus arguments, plus the
ability to answer.

## What Changes

- **A `Console` block joins the workspace**, docked and re-dockable like every
  other block under the tiling algebra (D40, canon 11) — never a floating
  overlay, never free-form. It is a first-class projection with the same status
  as the artboard and the inspector: chrome vs content split holds, the panel is
  structure with zero rows before anything is submitted (READINGS: *Panel
  taxonomy & always-live preview*: chrome vs content rendering split at every
  scale; a "run step" separate from the work surface contradicts the class).
- **The command registry gains typed arguments.** Today a registry entry is
  `{name, key, run}`; the console needs `Device Phone`, not a separate `Phone`
  verb per value. An entry declares an ordered list of typed, closed-set
  arguments, and the argument set is the type — so an illegal argument is
  refused before dispatch, never coerced (D52; READINGS: *Alfred / Raycast*:
  the manifest declares typed arguments and generates the types, so command
  surface and implementation cannot drift; *VS Code — command IDs as the
  contract*: bindings are data rows `{key, command, when, args}` — args are
  data).
- **Reading becomes a command kind.** The registry today holds only verbs that
  act. It gains entries that *report*: they mutate nothing and return one or
  more `{name, value}` rows — the same row block the inspector renders (D40:
  one definition, many placements). This is what makes the surface a
  *conversation* rather than a second keyboard.
- **Every mutating submission is one ledger op** (D32/D36) — appearing in
  history, undoable by the same mark-gesture undo, replayable. A console
  command that changes state without an op is a defect and a gate failure.
- **The console is a region of the one statechart** (D45): closed means no DOM,
  no listeners, no per-frame cost; open/closed/focused are configuration, never
  a shell boolean.
- **Output obeys the three legal string kinds.** A transcript row is a noun and
  a value, or a command echo — never a sentence. Kernel refusal prose keeps its
  single existing home, the status strip; the console shows the refused
  submission marked in the refusal crayon and nothing more.
- **The palette and the console become two renderings of one registry**, not
  two command surfaces. The set of names the console accepts SHALL equal the set
  the palette lists — mechanically, in the gate.

## Capabilities

### New Capabilities
- `console-projection`: the console law — one line that dispatches named
  registry commands with typed closed-set arguments, reports state as values,
  writes through the ledger, lives as a block in the tiling algebra, and costs
  nothing when its statechart region is inactive.

### Modified Capabilities
- `workspace-shell`: the *Command surfaces are renderings of one registry (D38)*
  requirement is EXTENDED — a registry entry gains typed arguments and a report
  kind, and the console joins the palette and the keymap as a third rendering.
  No existing requirement is removed; no chord is reassigned.

## Impact

- `ui/Shell.hx` — the registry entry type gains `args` and a report kind; the
  console block is built and torn down by the statechart region. No second
  dispatch path.
- `ui/Console.hx` (new) — parse, refuse, dispatch, render rows. Pure where it
  can be: line → `{command, args}` is a total function returning either a
  dispatch or a refusal, with no DOM and no state, so it is unit-testable
  without a browser.
- `ui/tests/TestShell.hx`, `ui/tests/audit.py`, `ui/verify_canvas.sh` — new
  mechanical checks (registry parity, ledger-op-per-write, zero-op-per-read,
  string law over console output, block-duplication, inactive-region cost).
- `ds/tokens.json` — ADDED `workbench.console.{min,max}` (dock extent). No
  existing token value changes.
- `editor` change — shares the ledger op path; see Open Questions (2).

## Alternatives rejected

- **A debug console behind a developer flag.** Rejected by D44: a surface that
  is displayed is ready and real, and a surface that exists to inspect the tool
  rather than to operate the creation is the "training wheels" the professional
  -tool law forbids. If it is worth rendering, it is worth being first-class.
- **A terminal emulator (pty, shell, filesystem).** Rejected by canon 19/20: a
  shell is a second language and a process boundary, and every mutation it made
  would bypass the ledger — which is the one thing the architecture may never
  allow. The user's word "terminal" names the *cadence* (a line, a reply), not
  the mechanism.
- **A parallel console command table.** This is the defect the change exists to
  prevent: two implementations of one verb drift, and the undo record, the
  shortcut, and the palette entry stop meaning the same thing. One registry,
  four renderings.
- **A natural-language prompt line.** That is the golem seam (D21/D49), and a
  console that guesses is statistical where the Determinism Principle requires
  linguistic: the console parses a closed grammar and refuses everything else.
  The golem may later *propose* a line into the console; it may never be the
  console.
- **Argument syntax bolted onto the palette instead of a docked block.** The
  palette is transient by design — it dismisses on invoke, so it cannot report a
  value that stays legible while the user keeps working, which is precisely what
  "talking to the application while I work" asks for. The two share the
  registry; only the surface differs.

## Non-goals

- No shell, no process spawn, no filesystem access, no network.
- No arbitrary expression evaluation and no scripting language — the IR is the
  scripting language (canon 19). The console's grammar is exactly the registry.
- No golem/natural-language interpretation of a line (D21/D49 own that seam).
- No log viewer, no stack traces, no developer telemetry surface — D43's
  observability board is a separate fold and a separate change.
- No new verbs. If a capability is not already a registry command, this change
  does not add it; it adds the *arguments* and the *report* kind only.
- No multi-line entry, no pipes, no composition of two commands in one
  submission (Open Question 5).
- No rebinding UI (D38's keymap surface queues behind `studio`).

## Open Questions

Recorded rather than resolved — none of these may be settled by inventing law.

1. **No distilled READINGS entry exists for the console/REPL reference class.**
   The interaction claims a console spec would normally ground — transcript vs.
   in-place result, history recall, entry affordance, how a live environment
   keeps an answer honest — are grounded here only by analogy to the palette and
   panel entries. The obvious corpus (Smalltalk workspace `do it`/`print it`,
   Glamorous Toolkit playground, Blender's console, Chrome DevTools console,
   Ableton/Resolve consoles) is **not distilled**, so this spec cites none of
   them. A scholar pass is the honest precondition for hardening the interaction
   requirements (R4 and R5 especially).
2. **There is no ledger op path in the UI today.** `ui/Shell.hx` mutates the
   runtime directly (`Eval.press`, `Eval.pulse`) and appends nothing; the
   property-grain op path is `editor`'s (D25) and is unbuilt. Requirement
   *Every write is one ledger op* is therefore either (a) blocked on `editor`
   landing its op path, or (b) this change defines the first one. The spec is
   written for (a) — the console binds to the op path by role — and the
   sequencing is the user's call.
3. **D36 is `proposed`, not `agreed`.** Task 0 gates implementation on the
   user's promotion. If D36 is vetoed, this change reverts to contested the same
   turn.
4. **The transcript staleness tension.** Face Law says a value is *what is true
   right now*; D44 says what is displayed is ready and real. A scrollback of
   past answers therefore displays values that *were* true. This spec resolves
   it by requiring transcript value rows to be live — re-derived each frame,
   removed when no longer derivable — which follows from the two laws. The
   alternative reading (a frozen transcript, honest because it is explicitly a
   record of past submissions, like the ledger itself) is coherent too and is
   **the user's to pick**; it would change R5 only.
5. **Composition.** One submission = one command in v0. Whether the console ever
   grows sequencing (two commands, a pipe, a repeat count) is a grammar
   question, not a surface one, and belongs to a decision — not to this spec.
6. **The default chord.** ⌘1–⌘9 are pages (D38); no decision names a chord for
   the console. The binding is a data row `{chord, command}`, so shipping it
   unbound is legal and the default is a one-line decision the user makes.
7. **Default dock edge.** D40 makes every block re-dockable, so the *default*
   placement (bottom edge under the dominant region, versus a side dock) is a
   face question the user answers at the live review, not a law this spec can
   derive.
8. **Lexicon entry for `console`.** D53 requires a new word to enter the closed
   lexicon by decision. `console` is proposed as that word; its only substring
   risk is the JS host `console.*` API, which this spec neutralises by forbidding
   host-console calls in Valoric source (a gate check) so a bare `rg console`
   returns exactly this concept. The registry entry for the word is the user's
   to grant.
