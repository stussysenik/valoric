# Tasks: console (D36 live projection)

> **Task 0 gates everything below it.** D36 is `proposed`, not `agreed` — no
> student session may start section 1 until the user promotes it. A later veto
> reverts this change to contested the same turn.
>
> Task 1.0 is a hard dependency, not a preference: there is no ledger op path in
> the UI today (`ui/Shell.hx` mutates the runtime directly and appends nothing),
> so section 5 cannot be honest until `editor`'s op path exists or this change
> is told to define it. Proposal Open Question 2 is the user's call.
>
> The *shape* gate is the spec; the *face* gate is the user's live review. No
> task below may be marked passed on visual grounds.

## 0. Gates (user)

- [ ] 0.1 User promotes or vetoes **D36** (live code projection / REPL cadence)
      — the console may not be implemented while it is `proposed`
- [ ] 0.2 User answers Open Question 2 (does the console bind to `editor`'s
      ledger op path, or define the first one?) and Open Question 4 (live
      transcript rows vs frozen transcript)
- [ ] 0.3 User grants `console` as a lexicon word (D53 registry entry)

## 1. Registry

- [ ] 1.0 Confirm `workspace` task 10.1 (command registry with hierarchical
      ids) has landed; if not, this change's section 1 subsumes it rather than
      forking it — one registry, never two
- [ ] 1.1 Widen the registry entry to the `Cmd` shape: `enum CmdKind { KAct;
      KRead; }`, `enum ArgType`, `Arg`, `Row`, `Cmd` with `args` and `read`.
      Every existing entry becomes `KAct` with `args: []` — zero behavior
      change, proven by the existing served verdicts staying green
- [ ] 1.2 Argument legal sets derived from their existing sources: `ADevice`
      from `ds/tokens.json` via `devs()`, `APage` from `PageKind`, `APart` from
      `NodeKind` via `Say`, `ANode` from the document, `ABool` closed. Unit
      test: adding a device to the token file widens `ADevice` with no list
      edited
- [ ] 1.3 Fold `Device`/`Phone`/`Tablet`/`Desktop` from four entries into one
      `Device <device>` entry with an `ADevice` argument; the toolbar dropdown
      stays a rendering of it (no regression in the `dev` served verdict)

## 2. Parse

- [ ] 2.1 `ui/Console.hx`: `enum Parsed { POk; PBad; }` and
      `parse(line, reg, rt): Parsed` — total, pure, no DOM, no state. Verb-first;
      trailing words are declared arguments in order
- [ ] 2.2 Refusal branches: unknown name, wrong argument count, argument outside
      its set — each returns `PBad` carrying a kernel `Refusal`
- [ ] 2.3 `TestConsole.hx`: parse unit tests over the golden document — every
      registry name parses, every refusal branch refuses, no branch dispatches,
      and `Ser.serializeApp` is fixture-identical after the whole suite

## 3. Read commands

- [ ] 3.1 `KRead` entries returning `Array<Row>`: `Selection`, `Device`, `Page`,
      `Frame`. Row `name` is a noun, `val` is the current value — both ≤32 chars
- [ ] 3.2 A `KRead` entry reporting the value a named part carries, taking an
      `ANode` argument, reading through `Eval.cellVal` and spoken by `Say` —
      never grammar vocabulary
- [ ] 3.3 Unit proof: every `KRead` command leaves the ledger head and the
      canonical bytes unchanged; `Selection` returns the same word the inspector
      renders for the same node, and the creation's own name when cleared

## 4. Block

- [ ] 4.1 ADD `workbench.console.{min,max}` to `ds/tokens.json` and emit in
      `ds/Emit.hx`; `ds/verify_ds.sh` green, both values `unit`-token multiples
- [ ] 4.2 Build the console from the existing panel block — title row, rows,
      resize separator — with no markup defined a second time; entry line is a
      native focusable input with the Face Law focus ring
- [ ] 4.3 Transcript rows render through the same row block the inspector uses;
      empty console = title row + entry line + zero rows, zero sentences
- [ ] 4.4 Drag/re-dock under the tiling algebra: release resolves to a split or
      snap on the 8u grid, clamped between the two new tokens, no overlap
- [ ] 4.5 Every console control carries a registry command id (D44/D38)

## 5. Write commands and the ledger

- [ ] 5.1 Bind to the ledger op path by role (see task 1.0 / Open Question 2): a
      document-mutating `KAct` submission appends exactly one `Op` named for its
      registry entry
- [ ] 5.2 Session-only `KAct` submissions (page, device, panel, preview,
      selection) append no op and change only statechart configuration
- [ ] 5.3 Unit proof: N ops → N+1 after one mutating submission; undo restores
      fixture-identical bytes; the op from a console invocation is byte-identical
      to the op from the palette invocation of the same command

## 6. Statechart

- [ ] 6.1 Console visibility and focus become a parallel region of the one
      statechart (D45) — no shell boolean; open/close by transition only
- [ ] 6.2 Inactive region ⇒ zero console DOM nodes, zero listeners, zero frame
      work; served verdict measures all three
- [ ] 6.3 Line history as bounded session state inside the machine, recalled at
      the entry line; not ledger data, not recoverable from the fold
- [ ] 6.4 Focused state suppresses artboard single-key tools; closing returns
      focus to the region that held it

## 7. Face

- [ ] 7.1 Live transcript rows: each row's value re-derived per active frame; a
      row whose value can no longer be derived is removed, never shown stale
      (revisit if the user picks the frozen-transcript reading, Open Question 4)
- [ ] 7.2 Refusal routing: `Refusal.render()` to the status strip only; the
      console row shows the echoed line in the refusal crayon and nothing else
- [ ] 7.3 Measure submit-to-answer with `performance.now`, print it in the
      status strip (mono type token) and write it to a stable DOM id

## 8. Gate

- [ ] 8.1 `ui/verify_canvas.sh` gains the seventeen mechanical checks the spec
      enumerates, each printing pass/fail by name
- [ ] 8.2 Every check proven failable against a mutated fixture or a mutated
      DOM — no check passes vacuously; record which mutation failed which check
- [ ] 8.3 Gate prints `NOT PROVEN:` for visual quality (live review), the
      default dock edge and default chord, and interaction cadence pending the
      console/REPL scholar pass; never runs while the review port is bound; root
      `verify.sh` sources it green

## 9. Scholar (blocking for R4/R5 hardening)

- [ ] 9.1 Distill the console/REPL reference class into `DOCS/READINGS.md`
      (Smalltalk workspace `do it`/`print it`, Glamorous Toolkit playground,
      Blender console, Chrome DevTools console) — source, mechanism-level
      takeaway, spec-impact line. Until this lands, the interaction requirements
      are grounded only by analogy and the gate says so

## 10. Live review (user)

- [ ] 10.1 Serve, hand the URL over, stop — the user's live review verdict lands
      in NOTES.md; gate re-runs after the review, results into `tasks/state.json`
