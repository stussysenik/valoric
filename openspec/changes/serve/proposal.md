# Proposal: serve (the served page is the product a client judges)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (Eval.fold, the
> gates), `emit` (the Html target + Inline/Sheet skins), `intake` (the front
> door that lands documents here). Blocks nothing. Origin: user direction
> 2026-08-20 — *"not just a demo, full product ready for production use-cases...
> the silent luxury polished fluid microinteractions product."*

## Why

**A paying client never sees the kernel. They see the served page.** The page at
`GET /c/<c>` is the product's face — the thing a restaurant owner shares, a
shopper shops in, a judge opens on their phone. Right now that page *works*
(buttons press, state changes, the fold is correct) but it does not *sell*: it
fetches CSS from a CDN, carries no SEO metadata, exposes no landmarks to a
screen reader, and ships without the microinteractions that separate a tool from
a toy. Functional is not sellable. This change closes that gap — the served
page inherits the same design laws (tokens, scale, roles) the workbench already
runs on, and gains the polish a paying client judges.

Three findings, each from the code rather than assumed:

1. **The page already speaks our tokens — but also loads a CDN.**
   `Site.html` emits `css(look)` (the full token pack as custom properties) and
   `frame()` (reset, type scale, responsive grid collapses), yet when `runtime`
   is on it *also* loads Tachyons from `unpkg.com` (Site.hx:154). A served page
   must be **self-contained**: no third-party fetch, no network dependency, no
   version drift. The token pack is the single source; the CDN link goes.
2. **The renderer is real, not demo-grade.** `Html.hx` is a full emit target
   with `El.tag`/`El.box`, `flex()`, grid classes, roles→elements, and the
   `paint()` skin seam. `Web.hx` is a complete reactive runtime
   (press/edit/patch/screen-routing/repeater/checkout). The gap is *quality*,
   not *existence*: microinteractions (hover/press/focus transitions, the
   section build-up that `runtimeCss` already staggers), responsive frames, and
   the a11y/SEO metadata a public page owes.
3. **Microinteractions are where "tool" reads.** `runtimeCss` already staggers
   section-in (`valoric-section-in`). That same grammar — cubic-bezier easing,
   the ≤100ms response bound, the token-driven surface roles — extends to every
   control: a press that responds in under a frame, a focus ring that is a
   *rule* not an afterthought, a screen transition that preserves the sense of
   place. These are not decoration; they are the felt quality that makes a
   person trust the page with their business.

## What changes

- **`kernel/eval/Site.hx`** — the page envelope. Drops the CDN `<link>` so the
  page is self-contained. Adds SEO metadata (title, description, Open Graph,
  JSON-LD structured data, canonical) derived from the document. Adds the
  a11y skeleton (lang, landmarks, skip link). Adds a performance budget gate
  (inline only, no render-blocking fetch).
- **`kernel/eval/Site.hx` → `frame()` / `runtimeCss()`** — the microinteraction
  grammar: every interactive control carries hover/press/focus/disabled states
  from the token surface roles; the section build-up easing is unified; motion
  respects `prefers-reduced-motion`.
- **`kernel/emit/targets/Html.hx`** — roles map to semantic HTML *and* ARIA
  where the element alone is not enough (a `nav` role becomes `<nav>`, a `head`
  becomes the correct heading level, `media` a `<figure>`). Alt text is
  required on images; a document that ships an img with empty alt is refused.
- **`kernel/eval/Web.hx`** — runtime microinteractions: a press gives immediate
  visual feedback within the frame budget; screen transitions animate rather
  than snap; focus moves to the region that changed (a11y).
- **`kernel/eval/Serve.hx`** (new, pure) — the self-contained export: one IR →
  one static HTML file (tokens inlined, no runtime), so a client can download
  their site. Tested under `--interp` against fixtures.
- **`kernel/verify_serve.sh`** (new) — the gate: a held-out fixture set, each
  served page asserted for self-containment (no external fetch), valid HTML,
  a11y landmarks, SEO metadata, and the render budget (first paint ≤ the token
  bound). Prints a scorecard.

## What does not change

- **The kernel is not touched.** `Eval.fold`, the gates, the IR — unchanged.
  This is a *target* change, exactly the kind `Target.registry()` was built to
  absorb without widening the algebra.
- **The canvas is not the product.** The workbench is the hand-edit layer. This
  change makes the *served* page sellable; it does not route the client through
  the canvas.
- **No new provider, no new network.** The page goes self-contained; the only
  fetch that leaves is checkout (a payment endpoint the merchant controls).

## Risks

1. **Inlining the full token pack bloats every page.** Mitigated by the pack
   being small (~3 KB) and by gzip; measured in the budget gate, not assumed.
2. **Microinteractions cost frames.** Mitigated by the ≤100ms pulse bound
   (Compiler Law) and by gating first-paint in `verify_serve`; an animation that
   blows the budget is a defect, not a feature.
3. **SEO metadata must be derived, not faked.** Mitigated by deriving title /
   description / OG from the document's real content (the headline, the first
   body text) — never a template, never a lie.
