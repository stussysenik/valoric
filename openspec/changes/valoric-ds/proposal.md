# Proposal: valoric-ds (Face Law)

> Supersedes `typed-scale` (parked): the scale folds into the substrate as
> data + emitter + lint, per that proposal's own re-derivation note. IR theme
> wiring remains M13.

## Why

The user killed further mockups (2026-07-26): the visual gate moves from
"mockup review" to "law + live workbench review." Agents building UI are a
stochastic process; this change is the grammar that disposes of their
proposals. The mockup's token layer survives as evidence (it was coherent);
its composition was slop — so tokens become closed data, composition becomes
named archetype constraints, and both are gate-enforced on human and agent
code identically (canon 20). Off-law pixels don't pass `verify.sh`, so slop
is unrepresentable, not reviewed away.

## What Changes

- `ds/tokens.json` — the single source of truth, canonical serialization:
  paper/ink ramps, the four-crayon law (blue=grammar, amber=golem-only,
  green=alive, red=refusal-only), type triples (13px base, ratio 1.333,
  4px-baseline line heights), the 8u space lattice with semantic ranks,
  radius/elevation/motion (Card-Moran-Newell aligned), focus ring.
- `ds/emit.nim` — deterministic emitter: tokens.json → `ds/valoric.css`
  (custom properties, committed, byte-stable regeneration). CSS is an
  emission target, never an authoring surface (canon 13).
- `ds/lint.sh` — the anti-slop gate over all UI source: raw hex forbidden
  outside tokens.json; any `px` literal must be a member of the emitted token
  value set; `font-size` only via type triples. Prints `NOT PROVEN:` for what
  it cannot check mechanically (crayon-meaning misuse, 3–5 element law).
- Workbench grammar constants: DockShell (VSCode grammar) and PageModality
  (Resolve) as normative numbers M11+ must consume — composition ruled by
  data, not taste.

## Dependencies

- D2 (styling) — reconciled, not violated: tokens are the source of truth;
  UnoCSS-style utilities remain a future 1:1 token-mapped registry entry.
- D1 only for the emitter's language (Nim, provisional).

## Non-goals

- No components, no HTML, no UI (M11+). No UnoCSS preset. No dark theme
  (tokens shaped so dark is a second total mapping over the same roles,
  added later without breakage). No IR theme wiring (M13).

## Success criteria

- Student implements from spec alone, zero questions.
- `ds/valoric.css` regenerates byte-identically; lint gate green on the repo
  and red on a planted violation (test proves the gate can fail).
