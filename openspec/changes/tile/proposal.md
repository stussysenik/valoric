# Proposal: tile

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `workspace`, `range`, `face`.
> Design register: Teenage Engineering (user direction 2026-07-29).

## Why

D40 says any block can be dragged and re-docked, and that drag obeys a tiling
algebra — split and snap on the 8u grid, never free-form overlap. D68 says a
box is sized by its slot and geometry changes only on an explicit act. Both
are law and neither is built. What exists is two fixed docks with resizable
widths (`ui/Shell.hx:135` clamps and snaps a grip to the unit), which is a
sidebar, not a workspace: the user cannot make the environment they want to
work in, they can only make the one shipped environment slightly wider.

The consolidation the product is missing is not a second codebase — mac and
web already share `ui.Main` (`mac/run.sh:28`). It is that the workbench is a
*fixed* arrangement. A tool you build *in* has to be a tool you can also
build. That is the difference between an app and an instrument.

## The algebra

The layout is an initial algebra of the same shape as the document, which is
the point — one pattern, used twice, so the tiling manager needs no concepts
the kernel does not already have.

```haxe
enum Pane {
  PLeaf(block: BlockId);
  PSplit(dir: Dir, r: Ratio, a: Pane, b: Pane);
}
```

Rendered geometry is the catamorphism from `Pane` into rectangles: a total
fold, so a layout cannot describe an overlap, a gap, or a lost block. Free-form
overlap is not forbidden by a rule — it is unrepresentable, exactly as an
off-scale margin is under `scale`.

`Ratio` is closed, and this is where "magic with proportions" lives:

```haxe
enum Ratio { R1_2; R1_3; R2_3; R1_4; R3_4; R1_5; R2_5; R3_5; R4_5; }
```

A seam drags continuously and **lands** on a member — sticky, with a detent,
never anywhere between. Every released layout is one a re-run would reproduce
byte-for-byte, which is what makes a workspace saveable ledger data rather
than a pile of pixels.

## What Changes

- **`ui/Tile.hx`** — `Pane`, `Ratio`, the fold to rectangles, and the four
  total operations: `split(pane, at, dir, ratio)`, `join(pane, at)`,
  `swap(pane, a, b)`, `size(pane, seam, ratio)`. Pure, no DOM.
- **Drop zones** — dragging a block over a leaf offers five targets (four
  edges, one centre). Edge drops split; centre swaps. The target is drawn as
  the rectangle the block will actually occupy, never a generic outline.
- **Sticky seams** — a drag shows the live ratio as a value (`2/3`) in
  monospace and snaps to the nearest member within the detent. Legal chrome
  under the string law: a ratio is a value, not a sentence.
- **Named commands** — every operation enters the registry, so each is
  reachable from the palette, a shortcut, and the undo record without a
  second implementation. Keyboard-first (D38): split, focus, swap, equalize.
- **Layout is ledger data** — a workspace arrangement is a document like any
  other; it is saved, restored, and undone through the same seam as an edit.
- **Space conservation gate** (D68) — dump every region's box, toggle and
  drag, dump again; untouched regions must be byte-identical.

## The Teenage Engineering register

The design direction, stated so the next session does not re-derive it. This
sharpens Face Law's existing density rules; it does not replace them.

- **Exposed structure.** Every seam is a visible hairline. Depth is drawn by
  the seam and the ground, never by a soft shadow pretending at elevation.
  `ElHard` before `ElSoft`; the interface reads as machined, not rendered.
- **Numerics are the ornament.** Ratios, sizes, counts and timings are shown
  as monospace values where they are true. This is the one decoration the
  string law permits, because it is not decoration — it is state.
- **Discrete over continuous.** Nothing slides freely. Every control clicks
  into a member of a closed scale, and the click is the feedback. `MoFast`
  (80ms) is the default; mechanical, never luxurious easing.
- **Achromatic ground, one accent.** Unchanged from the palette law — the
  four crayons mark state only. TE's colour is earned by restraint elsewhere,
  not by tinting the chrome.
- **Playful precision.** The instrument is dense and a little joyful to
  operate; the joy comes from the snap landing exactly where the eye expected,
  never from animation applied on top.

## Non-Goals

- Floating windows and free-form overlap. Unrepresentable by construction,
  and that is the feature.
- Continuous ratios. A workspace that cannot be reproduced from its record is
  not ledger data.
- A second component library. Everything placed is a block from the one
  library (D40); tiling arranges blocks, it does not draw them.
