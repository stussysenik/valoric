# B2B Generative Web Builder

## Why

Small businesses (restaurants, shops, portfolios, services) need web presence but can't afford designers or developers. Existing tools (v0, Lovable) generate inconsistent output — each generation is a gamble. Valoric B2B makes generation **deterministic**: same input always produces the same valid output, because a closed grammar decides structure and the LLM only fills parameters.

## What Changes

- New `b2b/` directory: vanilla PHP backend, jQuery + Tachyons frontend
- Deterministic generation pipeline: intent → params → IR → HTML
- BYOK model: user provides OpenAI/Anthropic API key, stored in localStorage
- Five business archetypes: restaurant, shop, portfolio, service, landing
- Single-page studio: prompt → preview → export

## Capabilities

1. User describes their business in natural language
2. System maps intent to a typed parameter vector (LLM-assisted, grammar-constrained)
3. Deterministic renderer produces complete HTML from parameters
4. Live preview updates on every parameter change
5. Export: download as self-contained HTML or deploy to static host

## Non-Goals

- No visual drag-and-editor (that's the Haxe tree's job)
- No multi-page applications (single-page marketing sites only)
- no CMS or dynamic backend (static output only)
- No authentication or user accounts (local-first)

## Decision Dependencies

- D108: IR is timeless, every frontend is a compilation target
- D109: corpus archetypes from public convention, not competitors
- D127: every property is a named parameter
- Face Law: the output must read as professional, not template
