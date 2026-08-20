# Spec: serve

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (Eval.fold, the
> gates), `emit` (the `Html` target, the `Inline`/`Sheet` skins, `El`), `intake`
> (lands documents here). Self-contained: implementable by a model that never
> saw the originating conversation.

The served page is the product a client judges. It is one self-contained
document: the token pack inlined as custom properties, the view tree as
semantic HTML, the evaluator riding along when the document carries controls,
nothing fetched. A page that is valid but not *sellable* — no SEO, no a11y, no
microinteractions, a CDN dependency — fails this spec.

Module layout: `kernel/eval/Site.hx` (the envelope, `frame`, `runtimeCss`),
`kernel/emit/targets/Html.hx` (roles→semantic HTML + ARIA), `kernel/eval/Web.hx`
(runtime microinteractions), `kernel/eval/Serve.hx` (static export, pure),
`kernel/verify_serve.sh` (the gate).

## ADDED Requirements

### Requirement: The served page is self-contained
`Site.html` SHALL emit a complete HTML document that fetches **nothing** from
any external host. The token pack, the frame, the runtime CSS and the evaluator
SHALL all be inlined. No `<link>` to a CDN, no `<script src>` to a third party,
no `url()` to an external asset. The checkout endpoint (a payment URL the
merchant controls) is the only outbound request and is made by `Web.checkout`,
not by the page load.

#### Scenario: No external fetch on load
- **GIVEN** any served page, static or runtime
- **WHEN** the HTML is parsed for `src=` and `href=` on `http://` / `https://`
- **THEN** none appear except the checkout endpoint, and the bytes pass through
  `Parse.parseApp` byte-identically under `--interp`, `--js` and `--cpp`

#### Scenario: The token pack is the single source
- **GIVEN** a token is added to `ds/tokens.json`
- **WHEN** a page is served
- **THEN** the token reaches the page's inline `<style>` and no other CSS source
  is referenced

### Requirement: The page carries the metadata a public page owes
`Site.html` SHALL emit, derived from the document's real content (never a
template, never a lie): a `<title>`, a `<meta name="description">`, Open Graph
title / description / type / url, a canonical `<link rel="canonical">`, and a
JSON-LD `Article` (or `LocalBusiness` when the document carries a store)
structured-data block. A document whose headline is empty SHALL be refused at
the gate with the empty field named — a page with no title is not served.

#### Scenario: Metadata is derived, not faked
- **GIVEN** a document whose headline is "Ramen Bar" and whose first body is
  "Tonkotsu, shoyu, miso. Open since 2019."
- **WHEN** the page is served
- **THEN** `<title>` is "Ramen Bar", the description begins "Tonkotsu, shoyu,
  miso", and the JSON-LD `name` is "Ramen Bar"

#### Scenario: An empty headline is refused
- **GIVEN** a document with no node carrying `role = head`
- **WHEN** the page is served
- **THEN** it is refused with the missing role named, and no page is emitted

### Requirement: The page is navigable by assistive technology
`Site.html` SHALL emit a skip link, a `lang` attribute, and landmark regions
(`<header>`, `<main>`, `<nav>`, `<footer>`) drawn from the document's roles.
`Html.hx` SHALL map roles to the semantic element `El.tag` already declares:
`head` → `<h1>`, `sub` → `<h2>`, `nav` → `<nav>`, `media` → `<figure>` (with
a `<figcaption>` when authored), `body` → `<p>`, `note` → `<small>`, `item` →
`<li>`, `val` → `<data>`. An image SHALL carry a non-empty `alt`; a document
that ships an img with empty alt is refused with the node named.

#### Scenario: Roles become landmarks
- **GIVEN** a document with a `head`, a `sub`, a `nav`, and a `body`
- **WHEN** the page is served
- **THEN** the HTML carries `<h1>`, `<h2>`, `<nav>`, `<p>` and the landmarks
  (`<header>`/`<nav>`/`<main>`) the envelope derives from them

#### Scenario: An image without alt is refused
- **GIVEN** a document whose img node has `alt = ""`
- **WHEN** the page is served
- **THEN** it is refused with the img's id named, and no page is emitted

### Requirement: Every interactive control carries the full state set
`runtimeCss` SHALL style every interactive control (button, input, checkout)
in **all** of its states — idle, `:hover`, `:active`, `:focus-visible`,
`:disabled` — drawn from the token surface roles (`--semantic-surface-raised`,
`--semantic-grammar-soft`, `--focus-ring`). A control that shows only an idle
state is a defect. Motion SHALL respect `prefers-reduced-motion: reduce`: the
section build-up and every transition collapse to `transition: none` under that
media query.

#### Scenario: A press is felt within the frame budget
- **GIVEN** a button in the runtime page
- **WHEN** it is pressed
- **THEN** the `:active` state responds in ≤100ms and the section build-up
  animates with the cubic-bezier easing `runtimeCss` declares

#### Scenario: Reduced motion collapses animation
- **GIVEN** the page served under `prefers-reduced-motion: reduce`
- **WHEN** a section builds up
- **THEN** no `animation` or `transition` applies and the content is visible
  immediately

### Requirement: The section build-up is the reveal, not a spinner
A page with more than one top-level section SHALL reveal its sections on a
stagger (the `valoric-section-in` animation `runtimeCss` already declares) once
`body.built` is set. At no point SHALL a spinner, a progress string, or a
pending-work sentence stand in for content. The build-up is the *only* reveal
mechanism; a page that reveals all at once or that waits on a spinner fails.

#### Scenario: Sections stream in
- **GIVEN** a page with three top-level sections
- **WHEN** the page loads
- **THEN** the sections are present in the DOM at opacity 0 and animate to
  visible on a stagger after `body.built` is set, and no spinner class or
  "Loading" string appears anywhere

### Requirement: A static export is one self-contained file
`Serve.export(app): String` SHALL be a pure function returning one HTML string
with the token pack and frame inlined and **no** evaluator — a document that
runs no controls. The output of `Serve.export` SHALL equal `Site.html` with
`runtime = false` for the same input, so there is exactly one rendering path.
`Serve.export` SHALL be tested under `--interp` against a fixture set: the
bytes are valid HTML, self-contained, and byte-identical across two calls.

#### Scenario: Export is deterministic and self-contained
- **GIVEN** a fixture document
- **WHEN** `Serve.export` is called twice
- **THEN** the bytes are byte-identical, valid HTML, and contain no external
  fetch

### Requirement: The gate proves the page sells
`kernel/verify_serve.sh` SHALL serve a held-out fixture set of at least five
documents and assert, per page: self-containment (no external fetch), valid
HTML, the a11y landmarks, the SEO metadata, the reduced-motion path, and a
first-paint budget (the inline CSS ≤ the token bound). It SHALL print a
scorecard: pages served, pages refused (with the reason), and the median
inline-CSS size. A page that fails any leg is a fail, not a pass with a note.

#### Scenario: The scorecard separates served from refused
- **GIVEN** the five held-out documents
- **WHEN** the gate runs
- **THEN** it prints served / refused counts as distinct numbers and a refused
  page never counts toward served
