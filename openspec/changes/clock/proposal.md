# Proposal: clock (time becomes a value)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (built,
> gate-green), `workspace` (owns the Motion page and the `Play` command).
> Proposal + spec + tasks; no code until the user approves.

## Why

`workspace` 5.4 shipped `Play` and the tree recorded what it actually is:

> Play is a stand-in: the kernel carries no clock, so Play advances every
> `TInt` cell by one per frame. That is what moves the counter, but it is not
> time. 5.5 has no motion properties to inspect because no node kind carries
> any (also why 5.3's timeline has zero rows).

Three surfaces are affected and all three are displayed:

- **`Play`** claims to start time and instead increments every integer in the
  document, including ones that are not time and were never meant to move.
- **The Timeline** promises "one track row per motion-carrying node" with a
  ruler in real time units, and can only ever draw zero rows, because nothing
  is motion-carrying.
- **The inspector** has no motion properties to show for the same reason.

D44 is a hard rule: displayed means ready. A control that renders and does
something other than what it names is the facade case, not a partial case, so
this is a defect in the tree today rather than an unbuilt feature.

## The finding: no engine is needed, and almost no kernel

The premise recorded with the gate — "a real motion clock is a kernel change" —
is true but far smaller than it sounds. Checked in the code before proposing:

- `Eval.pulse(rt, writes)` already takes cell writes and re-derives every
  dependent slot. Advancing a cell by an elapsed number of milliseconds is a
  pulse the kernel already performs, with no new entry point.
- Edges run **cell → slot** and nothing else, so "which nodes move" is a
  one-hop read of `App.edges`, not a graph traversal and not a new index.
- `Ops.coalesce` already collapses a run of writes to one path into one op,
  and the ledger's own capacity requirement is sized for 60Hz traffic
  (36,000 events in <6s). Playback needs no exemption from `state = fold(ledger)`.

What is genuinely missing is one fact the document cannot currently state:
**which cell is the clock.** Everything else follows from cells and edges the
algebra already has.

So the change is: `App` gains one optional field naming a `TInt` cell, `Play`
advances that cell by elapsed milliseconds instead of advancing every integer
by one, and the Timeline and inspector read the edges that already exist.

## What Changes

- **`App.clock: Null<CellId>`** — optional, so every existing document
  round-trips byte-identically and the goldens do not regenerate. Gate 2
  refuses a clock naming a missing cell or a cell that is not `TInt`.
- **Time is milliseconds, injected, never read.** The kernel never reads a
  wall clock; the shell passes the frame's elapsed delta, exactly as the
  ledger takes its logical tick from its caller. Same op sequence in, same
  state out.
- **`Play` advances the named cell only.** A document with no clock has no
  `Play` — the command is absent from the toolbar, the menu and the palette,
  because D44 forbids showing a control that cannot act.
- **Motion-carrying is derived, not declared.** A node is motion-carrying iff
  an edge sources it from the clock cell. Timeline rows and the inspector's
  motion section are that list — no new node kind, no property vocabulary, no
  second source of truth.
- **The Timeline's ruler reads the clock cell's value**, so its "real time
  values" become true rather than aspirational.

## What This Change Does Not Do

Each is a named later thing; this change refuses rather than approximates it:

- **Keyframes, easing, springs, and any authoring of motion over time.** That
  vocabulary is gated on the queued motion scholar pass (motion.dev/GSAP typed
  easing, D35/D36) and no spec may cite it until distilled. v0 stays read-only,
  exactly as the `workspace` spec already says.
- **A new node kind or a motion property on nodes.** The one-hop edge read
  makes both unnecessary; adding either would widen the algebra for nothing.
- **Scrubbing, looping, playback rate, or a transport beyond start/stop.**
- **Frame-exact replay of a playback run.** Coalescing collapses a run to one
  op by design, so replay restores the end of the run, not each frame of it.
  Stated here so it is a known bound rather than a discovered one.

## Capabilities

- `motion-clock` — the clock cell, its `Play`, and the two surfaces derived
  from it (delta spec in `specs/motion-clock/`).

## Dependencies and blast radius

- **kernel** — one optional field in `App`, one key in `Ser`/`Parse`, one gate-2
  check. Additive: absent field ⇒ current bytes, so `counter.json`,
  `kitchen.json` and the parity golden are byte-identical after the change.
  The additive-only law D64 established for `data` holds here unchanged.
- **workspace** — 5.3, 5.4 and 5.5 stop being stand-ins. Their spec text is
  corrected by this change's landing, not by this proposal.
- **ledger** — nothing. Playback writes ordinary cell writes through the
  ordinary path and coalesces by the ordinary rules.

## Open questions for the user

1. **Writer attribution.** An event carries `w: "human" | "golem" | "import"`
   — a closed set with no entry for a tick. A playback run is the consequence
   of a human pressing `Play`, so `"human"` is the honest reading and needs no
   widening. Recommend `"human"`. (0.8)
2. **Unit.** Milliseconds as an integer, because the ledger is integers-only
   and float refusal is a proven gate. A document wanting seconds derives them
   with the arithmetic it already has. Recommend milliseconds. (0.9)
3. **One clock per document.** A single optional field, not a list. Multiple
   independent timelines is a real product question and belongs to the motion
   change after the scholar pass. Recommend one. (0.85)
