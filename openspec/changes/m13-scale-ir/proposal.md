# Proposal: m13-scale-ir

> **Language: Nim — PROVISIONAL ON D1 (contested); laws are language-independent.
> Depends on: ir-core, valoric-ds. Implementation in a fresh student session —
> never this one.**

## Why

Taste becomes a lower bound when every style value is a member of a closed
algebra: the worst representable design is still coherent, because **if a
margin isn't on the scale, it doesn't compile**. The parked `typed-scale`
proposal proved this idea as a standalone TypeScript package; per its own
parking note, this change re-derives it where it always belonged — inside the
IR's type layer, so the same two gates that refuse an ill-typed edge refuse an
off-scale margin, and the same refusal teaches the scale ("13 is not a space
rank; nearest: group-pad(12), between-groups(16)"). This is canon 3 (all
scales closed enums) and canon 13 (CSS is an emission target, never an
authoring surface) made load-bearing: the golem and the human alike can only
*select* style, never invent it, so slop is unrepresentable — and
unrepresentable output is unbillable output.

## What Changes

- **Style layer in `kernel/ir.nim`**: closed enums over the Face Law token
  sets — `ColorRole` (semantic aliases only; ramps and hex are
  unrepresentable), `TypeStep`, `Radius`, `Motion`, reusing ir-core's
  `SpaceRank` — carried by a uniform optional `Style` object on every node
  kind (canon 4: one name per concept, every component).
- **Refusal that teaches**: the parser refuses numbers-where-tokens-belong
  with path-qualified messages naming the nearest on-scale tokens; hex refused
  with the roles-only law. Applicability (which prop on which node kind) is a
  gate-2 rule.
- **Composition closure** (`kernel/scale.nim`): the only style derivations are
  total, saturating, enum-to-enum functions (`tighter`/`looser`,
  `smaller`/`larger`, `soften`) — derived style stays on-scale by
  construction; token numerics are private to the emission path.
- **Theme = total mapping over roles**: light is v0, realized as the
  tokens.json semantic aliases; the kernel and IR are theme-blind, so dark
  arrives later as a second total mapping in ds with zero IR change.
- **Emission**: `cssOf(style)` emits deterministic declarations containing
  only custom-property references derived from token names — no pixel, no
  hex, no numeric literal survives into emitted style.
- **Canonical serialization**: token references serialize as names, never
  resolved values; the integers-only law is inherited; styled documents
  round-trip byte-identically.
- **Gate**: `kernel/verify_m13.sh` (wired into root `verify.sh`) — exact
  refusal messages, closure properties, styled-golden round trip, dual-target
  parity, ds cross-checks, and explicit `NOT PROVEN:` lines.

## Capabilities

- `scale-ir`: the typed scale wired into the IR (delta spec in
  `specs/scale-ir/`).

## Dependencies

- **Changes**: `ir-core` (Node, parser gates, path grammar,
  `kernel/canonical.nim`, `SpaceRank`) and `valoric-ds` (`ds/tokens.json`
  values are normative; `ds/valoric.css` is the emission cross-check). Wave
  order per VALORIC.mdx §9: M13 runs after ir-core's gates are green.
- **D1 (kernel language)** — contested; executing the standing Nim
  recommendation provisionally per D12 (agreed). A D1 veto re-targets
  bindings; every law here is language-independent.
- **D2 (styling)** — contested; this change is compatible with either
  outcome because it never authors CSS: CSS is an emission target of the
  typed scale (canon 13). A UnoCSS preset would be a future registry entry
  over the same tokens — explicitly `NOT PROVEN` here.
- **D8 (linter-enforced canon, agreed)** — served: the ds lint's off-scale
  detection gains its kernel twin; human code and golem code pass the same
  gates.

## Non-goals

- No theming UI.
- No user-defined scales (extension arrives via typed registry boundaries,
  later).
- No dark mode (a second total mapping in ds, later; zero IR change by
  design — that zero-diff claim is a printed `NOT PROVEN` until dark exists).
- No rendering — no DOM, no canvas, no visual output; this change is proven
  entirely by types, refusals, closure properties, and byte-stable
  serialization. The run projection (M11) consumes `cssOf`; it is not
  modified here.

## Success criteria

- A student session implements the change from the spec alone, zero
  clarifying questions, in ≤3 burst days.
- Every off-scale refusal in the spec is reproduced byte-exactly by the gate.
- Styled golden doc round-trips byte-identically; `nim c` and `nim js`
  produce byte-identical serialization, refusal renderings, and `cssOf`
  output.
- `kernel/verify_m13.sh` green from a clean clone, printing its `NOT PROVEN:`
  lines (dark theme, user-defined scales, UnoCSS preset registry entry,
  visual quality).
