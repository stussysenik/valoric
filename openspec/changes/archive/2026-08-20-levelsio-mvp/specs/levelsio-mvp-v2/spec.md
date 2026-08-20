# Spec: Levelsio MVP — Sellable Minimalist Version

> Refinement of `levelsio-mvp` after product grilling (2026-08-19). The original
> spec proved the loop (prompt → page → hosted URL). This spec makes it **sellable**:
> agencies/freelancers pay $30-100/seat to build client sites. Three things make that real:
> (1) generation that feels *alive* and produces *specific* content, not a static template;
> (2) drag-and-drop as the #1 editing paradigm; (3) landing copy that speaks the customer.

## Requirement: Landing page SHALL convert an agency/freelancer visitor

### Scenario: Agency owner evaluates the tool

GIVEN a freelancer/agency owner lands on `/`
WHEN they read the page without scrolling
THEN the headline states the value (a site for a client, fast)
AND the subhead names the customer and the workflow ("describe a client's business → get a live site")
AND a single Generate action is visible
AND no technical jargon appears (no "API key", no "IR", no "template")

### Scenario: First impression is a tool, not a toy

GIVEN the visitor has seen Squarespace / Webflow / v0
WHEN they view the landing page
THEN the density, type scale, and chrome read as a professional instrument
AND the example outputs shown are real business pages, not lorem ipsum

## Requirement: Generation SHALL feel alive and produce specific content

### Scenario: A page is generated

GIVEN a POST to `/api/generate` with `{"prompt":"A ramen bar called Noodle Nirvana in Brooklyn"}`
WHEN the browser navigates to `/c/<id>`
THEN the page builds up in real time — sections stream in over ~1.5s (hero, then content, then actions)
AND the business name from the prompt appears in the headline AND body (not a placeholder)
AND the content is vertical-specific (a restaurant shows a menu + hours + location; a shop shows products)
AND at the end the controls are interactive (buttons dispatch, inputs write cells)

### Scenario: Generation build-up is visible, not instant

GIVEN a served page is loading
WHEN the build-up plays
THEN each section enters with a short fade/translate (≤250ms per section)
AND a subtle progress affordance shows generation is underway
AND the total build-up is 800–2000ms (fast enough to feel instant, slow enough to feel made)

## Requirement: Drag-and-drop SHALL be the primary edit paradigm

### Scenario: User rearranges a generated page

GIVEN a served creation at `/c/<id>` in edit mode
WHEN the user drags a section (hero, menu, footer) vertically
THEN the section follows the pointer and drops into a new position on release
AND the other sections reflow to make room
AND the change persists to the ledger (undo restores the prior order)

### Scenario: User edits text inline

GIVEN a served page with a text element selected
WHEN the user clicks the text and types
THEN the text updates on screen immediately
AND the change writes one event to the ledger

## Requirement: Templates SHALL read as legitimate business content

### Scenario: Each vertical produces a credible page

GIVEN prompts for restaurant, shop, portfolio, blog, service
WHEN each is generated
THEN the page contains vertical-specific sections (not generic "Features/Fast/Simple")
AND the copy is concrete (real dish names, real prices, real hours) — not filler
AND the business name from the prompt replaces the archetype name everywhere it appears

## Normative

- **Face Law** (CLAUDE.md): achromatic, dense, 60/30/10, no prose, no roadmap state, no jargon. The landing page speaks the customer (agencies), not the architecture.
- **Compiler Law** (D137): Haxe for everything. The served runtime is the kernel compiled to JS. No new language for the editor.
- **Determinism** (D86): same ledger → same page. The build-up is a *rendering* of deterministic output, not a re-generation.
- **Drag-and-drop is #1**: it is the signature interaction. Built re-derived in Haxe/JS, never imported (D1). Keyboard-first, rebindable.
- **Minimalist essentialist**: the smallest version that is sellable. No feature that doesn't serve the agency workflow (build → edit → hand off/deploy).
