# Proposal: justify (a row can distribute its space)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: nothing. Blocks: any corpus
> archetype with a navigation, a hero, or a footer that sits at the bottom.
> Origin: user direction 2026-08-02 — *"to this day I've been unable to pretty
> much composite a basic navigation, body or anything… CSS GRID flexbox and
> such"*.

## Why

**A stack can only pack its children at the start.** `NStack(dir, gap, kids)` is
emitted by `Html.flex()` (`kernel/emit/targets/Html.hx:215`) as exactly:

```
display:flex; flex-direction:row|column; gap:var(--space-<rank>)
```

and nothing else. `justify-content` appears **zero** times in `kernel/` and
`ui/`. `flex-grow` appears zero times. There is no third value between "packed at
the start" and "packed at the start", at any zoom, in any target.

Three consequences, each read in the source rather than inferred:

1. **A navigation is inexpressible.** Every nav in the target class is one row
   with the mark at one end and the links at the other — `space-between`, or a
   spacer child that eats the remainder. The IR can say neither. The closest a
   document can get is a row of items butted together at the left with a fixed
   gap, which is not a navigation, it is a list.
2. **A page cannot hold its footer down.** A body that fills the space between a
   header and a footer is one child with `flex-grow:1`. Without it, a short page
   floats its footer up under the content and there is no parameter that moves
   it. `sect/foot.json` therefore renders correctly only when the content
   happens to be tall enough.
3. **A sidebar cannot take the remainder.** `NGrid` offers `Cols = C2|C3|C4|C6`
   — equal columns only, no span, no `1fr 3fr`. A 240px rail beside a content
   column that fills the rest is not a grid of equal columns and never was.

**What already works, so the change stays small.** `Style.align` is *not* the gap
— it emits `align-items:flex-start|center|flex-end` today
(`kernel/scale/Scale.hx:547–551`). Cross-axis alignment exists. It is coupled to
`text-align` in the same emission, which is a real defect but a smaller one, and
it is repaired below without changing a single existing byte.

The scope is therefore **two new parameters and one override**, not a layout
engine. That is the whole distance between "cannot build a nav" and "can build a
nav", and it is why this change is worth opening ahead of anything on the board.

## What Changes

| piece | shape | emits |
|---|---|---|
| `Style.justify` | `Option<Justify>`, `Justify = JuStart \| JuCenter \| JuEnd \| JuBetween` | `justify-content: flex-start\|center\|flex-end\|space-between` |
| `Style.grow` | `Bool`, default `false` | `flex-grow:1; min-width:0; min-height:0` |
| `Style.text` | `Option<Align>` — reuses the existing enum | `text-align: start\|center\|end`, overriding what `align` implies |

**Three rows on a node, in D127's exact shape**: a name, a type, a closed domain,
a value. No new node kind, no new lexicon word beyond `justify`, `grow` and
`text`, each of which returns zero hits under `grep -rIw` in `kernel/` and `ui/`
today, so the sgrep test (D53) passes on arrival.

**`grow` emits both min-axis zeroes deliberately.** `Scale.paint` does not know
the parent's direction, and a growing flex child without `min-width:0` (row) or
`min-height:0` (column) refuses to shrink below its content and overflows — the
single most common flexbox defect in production. Emitting both is inert on the
axis that does not apply, so the parameter stays a function of the node alone and
the classic bug cannot occur.

**`text` is an override, not a split.** `align` keeps emitting `text-align`
exactly as it does today; `text`, when present, is emitted after it and wins by
cascade order. Every existing document therefore serializes and emits to
byte-identical output, `parity.txt` stays **additive only**, and the golden emit
corpus does not regenerate. A navigation can now be vertically centered
(`align: center`) while its wordmark stays left-aligned (`text: start`) — which
is the composition the current coupling makes impossible.

## Non-goals

- **No grid spans, no fractional columns.** `NGrid` is untouched. A sidebar is
  built as a row with `grow` on the content child, which is what the parameter is
  for; a change that also widened `Cols` would be two changes.
- **No `space-around` / `space-evenly`.** Two more members of a closed enum that
  no archetype needs yet. `JuBetween` is the one a nav requires. Widening the
  domain later is additive and costs nothing.
- **No constraint solver.** D77 is elsewhere and gated on its scholar pass.
  Nothing here computes a layout from rules; three parameters name three values.
- **No wrap control.** `flex-wrap:wrap` is already hardcoded for rows in
  `Html.flex()`. Making it a parameter is a separate, smaller question.
- **No `NEach` axis.** `Html.hx:123` hardcodes an each as `flex(DV, Within)`.
  That rigidity is real and is **named here so a student session does not reach
  for it** — it is not in this change.
- **No drag semantics.** Whether the canvas drags into the flow tree (onlook) or
  in free x/y (penpot) is the open question in `place`, and it is untouched. This
  change is what makes either one have something to manipulate.

## Decisions this depends on

| decision | status needed | actual |
|---|---|---|
| D1 Haxe everywhere | agreed | **agreed** 2026-07-26 |
| D53 closed lexicon | law | three words, zero collisions, verified |
| D108 IR is timeless, targets are rows | law | six targets emit in one change |
| D127 every property is a named parameter | law | this change is that law's smallest instance |
| D77 constraint solver | *not needed* — explicit non-goal | proposed, scholar-gated |

## Open questions

**Q1 — is `justify` legal on `NGrid`?** The spec says **no**: a grid's columns
are equal by construction, so there is no free space along the main axis to
distribute, and `justify-content` on a CSS grid means something different from
what it means on a flex row. Gate 2 refuses it, the way `Parse.hx:247` already
refuses `fg` on a grid. If the owner wants grids to justify, that is a different
requirement and needs the grid's own semantics written first.

**Q2 — should `grow` be an integer weight rather than a flag?** `flex-grow:2`
lets two children split the remainder unevenly. The spec chooses **`Bool`**
because no archetype needs a weight, because a weight is a second unbounded
integer in the document, and because widening `Bool` to a closed weight enum
later is additive. Recorded so the choice is deliberate rather than forgotten.
