# Valoric Domain

Valoric is a generative web builder: type a sentence, get a live URL, edit text, done. The kernel is a typed IR compiler that transforms intent into running applications through a closed grammar. The product is a Vercel-deployed app that serves folded ledgers as live pages.

## Language

**App**:
The root document. Contains cells, edges, a root node, optional clock, optional fork. Schema version is exactly 0.
_Avoid_: Project, document, creation (use the specific term)

**Node**:
A UI element with a kind, style, and role. Nine kinds: stack, text, button, input, each, img, grid, screen, checkout.
_Avoid_: Element, component, widget

**Cell**:
A reactive value with a type and optional init or derived expression. Types: int, string, bool, list, record.
_Avoid_: State, variable, field (unless it's a record field)

**Edge**:
A wiring from a source (cell or field) through a function to a destination node slot. Carries optional animation.
_Avoid_: Binding, connection, wire (unless informal)

**Ledger**:
An event-sourced log of operations. Versions form a DAG. State is `fold(ledger)` from genesis to head.
_Avoid_: History, log, event log (unless informal)

**Op**:
An operation with forward and inverse patches. Named, timestamped, hashed. Invertible.
_Avoid_: Change, mutation, edit (use "edit" only for user actions)

**Rt**:
The runtime snapshot. Folded from the ledger. Contains cell values, slot assignments, derived cell state. Immutable — every step returns a new Rt.
_Avoid_: State, runtime, evaluation (unless informal)

**Refusal**:
A typed rejection with gate, path, and message. Returned when a document violates an invariant. Data, not an exception.
_Avoid_: Error, exception, failure (unless informal)

**Corpus**:
A set of archetypal applications (restaurant, comic shop, portfolio). Structural claims about what parts an application has. Each entry names its provenance.
_Avoid_: Template, theme, sample

**Creation**:
A stored generation. Has a unique ID (version hash), a ledger, and a served URL. Can be edited, forked, listed.
_Avoid_: Site, app, page (use "page" only for the served HTML)

**Selection**:
The currently selected node (or none). One value; canvas, inspector, and layers are three renderings of it.
_Avoid_: Selected node, current node, active node

**Cohesion**:
The principle that canvas, inspector, layers, and code view are four render functions over one `Rt`. No sync protocol — just fold and render.
_Avoid_: Sync, observer, projection (unless informal)

**Face Law**:
The design does the talking. Chrome is achromatic, dense, one action. No prose, no roadmap state, no explanation. Three string kinds only: noun, value, command.
_Avoid_: UI rule, design guideline, style rule

**Gate**:
A validation boundary. Gate 1 (shape) and Gate 2 (graph). A document that fails a gate cannot exist and cannot be billed.
_Avoid_: Validation, check, test (unless informal)

**Command**:
A named action in one registry. Yields a shortcut, menu item, palette entry, and undo record from one definition.
_Avoid_: Action, operation, function (unless informal)

**Parametric**:
Every property is a named parameter — one row of (name, type, domain, value). The visual state of an app is exactly the vector of those values.
_Avoid_: Property, attribute, setting (unless informal)
