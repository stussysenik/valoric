# Proposal: typed-scale

> **PARKED 2026-07-26 — gated on D1.** This proposal predates the ancestor study
> and assumes a standalone pure-TypeScript package; the current direction folds
> the typed scale into the IR's theme/type layer (roadmap M13, see
> DOCS/VALORIC.mdx). Re-derive from this text once D1 is promoted; do not
> implement as written.

## Why

Valoric's thesis is that invalid software must be unrepresentable. The smallest place to prove it is the design scale: today's frontend admits any pixel value, any font size, any gap — an open space where both humans and LLMs produce incoherent output. `typed-scale` closes that space. It is the first OSS drop of the substrate, has zero dependencies, and every later subsystem (panel-shell, node-graph, IR) consumes it. It is also the cheapest live test of the teacher/student workflow: a student model implements this spec without ever seeing the originating conversation.

**Taste becomes a lower bound:** when every spacing, type, and color value is a member of a closed, branded algebra, the worst representable design is still coherent. If a margin isn't on the scale, it doesn't compile.

## What Changes

- New package: `@valoric/scale` — pure TypeScript, no runtime dependencies, no DOM.
- Closed token algebras as branded literal unions (`as const`-derived, no `enum`):
  - **Spacing/gaps** — a modular scale (single ratio, named steps); arbitrary numbers rejected at the type level
  - **Typography** — font size + line height + weight as coupled valid triples (no free combination of size and line height; illegal pairings unrepresentable)
  - **Color** — role-based tokens (surface, ink, accent, states), not raw hex; light/dark as total mappings over the same roles
  - **Radii, elevation, motion durations** — small closed sets, motion durations aligned to the Card-Moran-Newell constants (<100ms feedback tier is a named token)
- Composition rules typed as functions over the algebra (e.g., a gap between two scale steps is itself a scale step — closure property), with type-level tests (`@ts-expect-error`) proving invalid values fail to compile.
- Canonical, deterministic serialization of a scale definition (diffable JSON — the first exercise of the IR serialization law).

## Capabilities

- `typed-scale`: the closed design algebra (new capability; delta spec in `specs/typed-scale/`)

## Non-goals

- No rendering, no CSS generation, no StyleX/UnoCSS adapter (that is panel-shell's consumer concern)
- No theming UI, no user-defined scales (extension via typed boundaries arrives with the kernel)
- No React/DOM/framework coupling — the package must be consumable from any projection
- No LLM integration
- No visual output of any kind — this change is proven entirely by its types, tests, and serialization

## Success criteria

- A student session implements the package from the spec alone, with zero clarifying questions
- `tsc --strict` passes with `noUncheckedIndexedAccess` + `exactOptionalPropertyTypes`; all `@ts-expect-error` type tests hold
- Serialization round-trips byte-identically (canonical form)
