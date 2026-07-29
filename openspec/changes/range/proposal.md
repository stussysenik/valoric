# Proposal: range

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `kernel`, `scale`, `face`.

## Why

`scale` closed the style algebra so nothing off-scale compiles. It did not make
the algebra *wide*. `Style` carries six properties — `bg fg motion pad radius
step` — and `TypeStep` stops at 24px, so every document Valoric can emit is
flex boxes on a card in system sans under 24px, with no rule, no measure, no
weight, no family, no elevation, no image, no grid.

That is not a weak demo of a strong engine; it is the engine's ceiling. The
evidence is `bin/site/`: twenty-one files permuting theme × locale, which are
the *cheap* axes, over a design axis with exactly one value. Twenty-one
renders of one page read as a test matrix because they are one.

Held against the target class, the gap is nameable. The reference portfolio
(`blue-red-and-purple-website/SPEC.md`) carries four design directions —
`essential` (hairlines, whitespace, restraint), `brutal` (solid 6px borders,
hard offset shadows, expanded display type), `clay` (soft depth, rounded
geometry), `editorial` (serif display, measured column). **Not one of the
four is representable today**; `brutal` fails on `border` alone, and all four
fail on display type. A theme that only remaps colour will always produce four
recolourings of the same page — which is exactly what shipped.

Widening the algebra keeps the `scale` law intact and inverts the outcome: the
worst representable design stays coherent (every value still a member of a
closed enum), while the *best* representable design becomes a Cargo-class
page instead of a stack of boxes. Unrepresentable output is unbillable output
(scale's own argument) — and a portfolio nobody would pay for is the same
loss from the other side.

## What Changes

- **Seven style properties**, each `Option<T>` over a closed enum, each
  emitting `var()` references only: `border` (stroke × paint), `shadow`,
  `measure`, `align`, `family`, `weight`, `track`.
- **A display register on the type ladder**: `Ts5 Ts6 Ts7` (32/40, 48/56,
  72/76). Chrome remains 11/12/14 — the display steps are refused in `ui/`
  by the existing chrome-neutrality gate, so Face Law's editorial/chrome split
  becomes a compile error rather than a convention.
- **Two node kinds**: `NImg(src, alt)` — a work index without imagery is not a
  portfolio; `alt` is non-empty by gate. `NGrid(cols, gap, kids)` over a closed
  `Cols` — the work grid that `NStack` cannot express.
- **Emission order is typographic, not alphabetical**: `step` writes the
  `font` shorthand and therefore precedes `family`, `weight`, `track`, which
  override it. The order is fixed and total, so emission stays deterministic.
- **New tokens** in `ds/tokens.json`: `stroke`, `weight`, `measure`,
  `elevation.hard`, `type.scale.5/6/7`. Every one reachable from an enum name;
  no numeric literal survives into emitted style.
- **`theme` becomes `mode`**: a mode is a total token mapping that co-varies
  family, weight, stroke, radius, and elevation together — not a palette swap.
  This needs no new machinery (`Site.themed`/`pack` already merge token packs);
  it needs the tokens above to exist so there is something to vary.
- **Gate**: `kernel/verify_range.sh` — emission determinism and literal
  freedom for every new property, `alt`-required refusal, display-step refusal
  in `ui/`, mode-pack totality, and styled round-trip through the canonical
  serializer.

## Non-Goals

- Hover, focus, and other interaction states. Motion has a `Style` slot
  already; state selectors are a separate change and are not needed for a
  static portfolio.
- Asset bytes. `NImg.src` is a path resolved at emission; D55's typed asset
  node referencing embedded bytes lands with `data`.
- Free-form CSS. Every addition here is a closed enum. The point of `scale`
  is preserved exactly: select style, never invent it.
