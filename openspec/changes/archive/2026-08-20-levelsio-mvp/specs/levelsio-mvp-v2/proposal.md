# Proposal: Levelsio MVP — Sellable Minimalist Version

> Refinement after product grilling (2026-08-19). Original `levelsio-mvp` proved the
> loop (prompt → page → hosted URL, 13/13 deploy gate). This makes it **sellable**.

## Why the refinement

Agencies and freelancers ($30-100/seat) build sites for clients — that's the customer
that pays $10k/month. Three gaps block them today:

1. **Generation feels dead.** A static template served instantly reads as "dummy." It must
   feel *alive* — sections build up, content is vertical-specific and carries the client's name.
2. **No real editing.** Drag-and-drop is the #1 paradigm. Without it the product is a
   generator, not a tool. A tool is what teams pay for.
3. **Landing speaks tech, not the customer.** "API key," generic filler — an agency owner
   tunes out. The copy must name their workflow and show real business pages.

## What Changes

| Piece | From | To |
|-------|------|----|
| Generation | Instant static template | Build-up animation, vertical-specific content, name injected everywhere |
| Editing | Text-only / none | Drag-and-drop section reorder + inline text edit, persisted to ledger |
| Landing | "Generate a website" + API key | Agency value prop, real example outputs, no jargon |
| Templates | Generic "Features/Fast/Simple" | Concrete vertical content (real dishes, prices, hours) |

## Non-goals

- No full visual canvas editor (drag sections, not free-place pixels) — minimalist.
- No multi-page, no auth, no CMS — single marketing site per creation.
- No new language — Haxe→JS, the kernel already runs in the browser.

## Capabilities

1. Agency owner lands, reads a value prop that names them, generates a client site in <30s.
2. The page builds up alive, says the client's name, shows vertical-specific content.
3. They drag sections to rearrange, click text to edit — it persists.
4. They hand the client a live URL, or pay to remove branding / add a domain.

## Decision deps

D137 (Haxe), D86 (determinism), D107 (DnD re-derived, not imported), Face Law, D109 (corpus archetypes).
