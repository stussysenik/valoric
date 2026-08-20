# Spec: Levelsio MVP

## Requirement: Landing page SHALL serve a single-prompt generation form

### Scenario: Stranger generates a page from a sentence

GIVEN a browser at `/`
WHEN the user types "A ramen bar called Noodle Nirvana in Brooklyn" and clicks Generate
THEN the page POSTs to `/api/generate`
AND the response includes a creation id
AND the browser navigates to `/c/<id>`
AND the served page shows the business name, description, and at least one interactive control

### Scenario: Generation refuses invalid LLM output

GIVEN the LLM returns HTML instead of the IR grammar
WHEN the response reaches the repair gate
THEN the refusal names the gate and path
AND the landing page shows the refusal text, not a blank or broken page
AND no creation is stored

## Requirement: Generate endpoint SHALL create and store a servable creation

### Scenario: Successful generation

GIVEN a POST to `/api/generate` with body `{"prompt": "A comic shop"}`
AND the golem provider returns valid IR bytes
WHEN the handler runs
THEN the IR is parsed through gate 1 and gate 2
AND on refusal, a 400 with the pathed refusal is returned
AND on success, the document is stored in the KV-backed store
AND the response is `{"ok": true, creation: "<hash>"}`

### Scenario: Template path (no LLM key needed)

GIVEN a POST to `/api/generate` with body `{"template": "restaurant"}`
WHEN the handler runs
THEN the corpus archetype is loaded
AND a creation is seeded without any LLM call
AND the response is `{"ok": true, creation: "<hash>"}`

### Scenario: No key and no template

GIVEN a POST to `/api/generate` with body `{"prompt": "A bakery"}`
AND no server-side LLM key is configured
WHEN the handler runs
THEN a 400 is returned with a message naming the missing key
AND no creation is stored

## Requirement: Serve endpoint SHALL render a live, running page

### Scenario: Served page draws and dispatches

GIVEN a stored creation at `/c/<id>`
WHEN a browser GETs the URL
THEN the response is 200 with `content-type: text/html`
AND the HTML includes the embedded kernel runtime (`window.V`)
AND every button carries a handler that dispatches through `V.press`
AND every input writes to a cell through `V.into`
AND the counter cell starts at its init value

### Scenario: Missing creation returns 404

GIVEN no creation at `/c/doesnotexist`
WHEN a browser GETs the URL
THEN the response is 404

## Requirement: Cohesion layer SHALL keep canvas and views in sync from one state

### Scenario: Selection changes propagate to all views

GIVEN a loaded document with a canvas rendering
WHEN the user clicks a node on the canvas
THEN the selection value is set
AND the inspector panel re-renders to show that node's properties
AND the layers panel re-renders to mark that row as selected
AND the code view re-renders to show that node's IR fragment
AND no explicit "sync" call was made between panels

### Scenario: Property edit propagates to canvas and other views

GIVEN a selected text node showing "Hello"
WHEN the user changes the inspector field to "Goodbye"
THEN one event is written to the ledger
AND the fold re-runs
AND the canvas re-renders the node with "Goodbye"
AND the code view re-renders the fragment with "Goodbye"
AND the layers panel re-renders (content may affect row value)

### Scenario: Document mutation preserves selection

GIVEN a selected node
WHEN an undo is dispatched
AND the prior state is restored
AND the selection still names a valid node in the restored document
THEN the inspector shows the restored node's properties
AND the layers panel marks the restored node

## Requirement: Edit endpoint SHALL update text and reflect on next serve

### Scenario: Customer edits text

GIVEN a served creation at `/c/<id>/edit`
WHEN the user changes a text field and submits
THEN a POST to `/c/<id>/lang` is made
AND the lang overlay is stored
AND the next GET `/c/<id>` serves the edited text
AND no new version is created (lang is an overlay, not a mutation)

## Requirement: Vercel deployment SHALL build and serve the app

### Scenario: `vercel deploy` succeeds

GIVEN the deploy directory contains `vercel.json`, `api/*.js`, `public/*`
WHEN `vercel deploy --prod` runs
THEN the build compiles Haxe to JS for the API routes
AND the static files are served at the site root
AND the API routes are reachable at `/api/*`
AND a generated page is reachable at `/c/*`

## Normative

- **Face Law** (from CLAUDE.md): the landing page is achromatic, dense, one action. No prose, no roadmap state, no explanation of what the product is for.
- **Compiler Law** (D137): Haxe for everything. No TypeScript in the kernel or API layer.
- **Determinism** (D86): a served page is a fold of its ledger. Same ledger, same bytes, same behavior.
- **Primitive Law** (D107-D109): the IR is timeless. Vercel is a deployment target, not an architecture.
