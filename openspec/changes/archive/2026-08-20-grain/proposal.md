# Proposal: grain (the intent continuum)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `canvas` (built,
> gate-green), `editor` (selection, the property seam), `place` (the camera —
> the cuff is anchored in scene coordinates). Blocks: `intake` (the interview
> proposes *through* this instrument). Supersedes nothing.
> Origin: user direction 2026-07-30 — *"kittl very similar concept hasn't the
> one progressive continuum user generative pattern… the standards of the
> generative ui commerce interface or in general in the field of guis and such
> has been not finished"*, plus *"the more like accessible draggable handles and
> controls you give me the better"* and *"treat it as like web linear and such
> project but you're doing it in haxe"*.

## Why

**The generative interface has no interaction model, and the literature already
wrote one.** Measured against the user's own screenshot of Kittl
(`DOCS/READINGS.md` § The intent continuum), every shipped generative design
tool carries the same five discontinuities:

| # | Discontinuity, as shipped | Mechanism it violates |
|---|---|---|
| 1 | Language and manipulation are two surfaces over one artifact — a chat box floating over the artboard, detached from the selection it acts on | Instrumental Interaction (CHI 2000): one instrument set, applied polymorphically |
| 2 | The intent is a dead record — `Prompt Details` is a truncated frozen string behind `More` | Adjustment (CHI 2025): a relationship is tuned in place, not consumed on submit |
| 3 | Generation is a modal wait — a `Thinking…` pill replaces the artifact's liveness | Tanimoto level 4: the artifact stays live while the environment predicts |
| 4 | The result is a leaf — raster pixels, so refinement restarts from zero | Output-directed programming (UIST 2019): the result is structure, and structure has handles |
| 5 | History is a rollback list — undo, redo, an icon; no branch, no addressable point | Graphical Histories (InfoVis 2008): history is a forkable space |

None of these is an unsolved research problem. Predictive Interaction shipped
selection-scoped ranked previews in 2015; Sketch-n-Sketch put manipulation and
language over one artifact in 2016–19; Horvitz specified the uncertainty
coupling in 1999. **Incumbents replaced all of it with one text box because
their artifact is a string**, and a string cannot carry a grain, a handle, a
preview, or a fork. Valoric's artifact is a typed graph, so every one of those
mechanisms is a projection it can afford.

The industry state confirms the opening rather than closing it: three competing
generative-UI wire protocols exist in 2026 (A2UI, Open-JSON-UI, MCP Apps) and
one framework advertises supporting all three. Every one of them standardises
the **wire format**. None standardises the **interaction** — how a person
scopes, steers, previews, refuses, or re-runs. That is the contested ground,
and this change is Valoric's claim on it.

## What changes

The claim in one sentence: **grain is a dial, not a mode.** One instrument
carries every act — a drag, a key, a command, and later a sentence — and the
user holds a dial that says how much of the document the next act may touch:
a property, a part, a branch, the whole document. This is Horvitz's "scope the
precision of service to match the uncertainty" made into a visible control the
user holds, and Parasuraman's adaptable-automation result is why the user holds
it rather than the model.

Five modules, three of them new:

- **`ui/Grain.hx`** (new) — the `Grain` enum, the ladder, and the pure resolver
  from `(document, selection, grain)` to the set of node ids an act may touch.
  No DOM.
- **`ui/Cuff.hx`** (new) — the floating instrument bar: the geometry that
  anchors it above the selection box without ever overlapping chrome, and the
  pure row model of what it carries. The DOM build stays in `Shell`.
- **`ui/Grip.hx`** (new) — the handle set: eight box grips plus the typed gap
  grip, their hit boxes in scene coordinates, and the pure `(grip, delta) →
  property edit` rule.
- **`ui/Edit.hx`** — two new pure moves, `kill` (remove a subtree) and `twin`
  (duplicate a subtree with minted ids), reaching the document through the one
  existing seam.
- **`ui/Shell.hx`** — `St.grain`, the registry entries (so each act yields its
  shortcut, its menu row, its cuff button and its ledger step from one line),
  the cuff's DOM, the overlay draw of the grips.

**The typed gap grip is the change's signature.** A stack's `gap` is a
`SpaceRank` — seven closed ranks, `Micro … Page` (`kernel/ir/Ir.hx:19`). Drag
the grip between two children and the gap steps through those seven ranks,
reading its rank name as it moves. The gesture is Figma's auto-layout gap drag;
the difference is that **no illegal value exists along the drag**, so there is
nothing to validate, clamp, or undo. That is canon 1 arriving under a finger,
and it is the smallest complete demonstration of why the substrate matters.

Handles are the user's stated priority and they are also the honest answer to
discontinuity 4: whatever this instrument produces — a drag today, a proposal
once `intake` lands — arrives as typed nodes, and **every typed node gets grips
and inspector rows by construction**. There is no path by which a result can be
a leaf.

## What does not change

- **No generation.** The language line, the proposal lifecycle, and the image
  intake are `intake`'s, specced separately and sequenced after. `grain` builds
  the instrument the proposer will speak through; it displays no control it
  cannot yet run (D44).
- **No new coordinate space.** The cuff and the grips are placed by `place`'s
  camera mapping. If `place` has not landed, task 1's note says exactly what to
  do instead.
- **No document format change.** `Grain` and the cuff are session state; every
  act it dispatches is an existing typed op through the existing morph seam.
  `Ser.serializeApp` bytes are unchanged by any grain or cuff state.

## Lexicon

Three words enter the closed lexicon by this decision (D53): **`grain`** (the
scope dial), **`cuff`** (the instrument bar that wraps the selection), **`grip`**
(one draggable handle). Each is a single bare word, atomic, and returns exactly
its concept under `rg`. `handle` is rejected — it collides with event handling
throughout the tree.

## Risks

1. **The cuff competes with the inspector.** Two surfaces that both edit the
   selection is the duplication D40 forbids. Resolved by division rather than
   taste: the cuff carries **acts** (commands that change structure), the
   inspector carries **values** (properties). A row that shows a value belongs
   to the inspector; a button that runs a command belongs to the cuff. The gate
   asserts no command name appears in both.
2. **Grips over a layout IR.** The IR positions by `pos` rank inside a stack,
   not by absolute geometry, so a corner grip cannot mean "resize to 240px".
   Resolved by mapping each grip to the typed property it actually owns — gap,
   pad, measure — and by **not drawing a grip that has no property behind it**.
   A grip that cannot write is a dead control (D44).
3. **The dial is invisible work.** A control whose effect is only felt later
   reads as decoration. Resolved by the dial carrying its value — it names what
   it currently holds (`Button`, `Column`, `App`) and the overlay outlines that
   set, so widening the grain is visible before any act runs. This is
   feedforward (CHI 2013), and it is a gated scenario rather than a hope.
