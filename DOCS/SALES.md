# Valoric — the business problem and the offering

Rendered from the one body (`DOCS/VALORIC.mdx`, the sales register over
the direction and demo registers) by `tasks/Body.hx`. The prose below is
the register itself; the tables beneath it are derived and cannot claim
what is not on disk.

## The problem — the AI builders charge you to fail

The sub-$50 AI website builders keep 23% of their paying users (gross
revenue retention), and their own forums say why. Complaint #1 everywhere is
**paying for failures**: half of Bolt's tokens burn on error messages, and
Figma Make charges 75 credits for a prompt it fails. Complaint #2 is
**regeneration roulette**: every edit risks breaking the last feature that
worked — the app that was 80% done breaks at 90%, and the next fix is another
prompt, and another charge. In the 2026 AI-in-Design survey (900+ designers):
the average toolstack grew from 3 to 7 tools in a year, and half of
respondents ship AI code to production.

The incumbents cannot repair this, because it is their cost structure, not
their bug: probabilistic generation is what they sell. Since their 2025
peaks, traffic is down — Lovable −40%, v0 −64%, Bolt −27%.

The buyer is the iteration victim: used Lovable, v0 or Bolt, got 80% of the
way, watched the AI break it — and now pays a monthly fee for a website that
must stay alive after creation. A comic shop with a menu, hours and a pull
list does not have a team; it has a website that must not randomly break.

## The offering — a compiler, not a generator

Valoric builds websites as one typed document. The AI proposes; the grammar
decides. What the grammar cannot say does not exist — a broken layout, a
hallucinated button, a deleted feature — so an invalid page is
**unrepresentable**: it cannot be generated, and it cannot be billed. The
sentence no incumbent can say: *you cannot be billed for a failure —
failures are unrepresentable.*

Two doors into the same product:

- **Scan & renovate.** The customer has a site. She pastes its URL; Valoric
  reads its content — name, hours, menu or inventory, prices, photos, contact
  — and builds a new page from it, assembled beside the old one for
  comparison. What does not import is what she does not want: tracking
  scripts, carousels, popups and dead plugins have no place in the grammar,
  so the grammar removes them by refusing them. The sale is a before/after
  anyone can judge in one screenshot.
- **Build from zero.** An interview, not a prompt: the customer answers
  questions about the place, and the page assembles as she answers — one
  section at a time, each section checked before the next one exists.

Either door lands on the same object: a live URL, nothing to install,
nothing to configure. Every change ever made is a stored event — undo,
replay and the full history are reads, not features — and an edit cannot
produce an invalid page, because invalid states never compile. The same code
that runs the editor runs the served page, byte for byte: what a client sees
is exactly what was built.

The substrate is free and open source. The paid tier is a flat **$40/mo,
no credits, no metered failures** — bring your own model key if you prefer.
The first two engagements on the scan door are a comic shop and a ramen bar —
Strange Ways Comics (Greensboro, NC) and Kin No Tori Ramen Bar — both live
sites today.

_Proof follows: what exists today is gated, and what is not listed is not
ready — there is no other sentence for it._

## What exists today

Nothing above names a capability that is not built, and a demo appears
only when its artifact is present and fresh. The demo URLs serve from
the local build until public hosting is proven. What is not listed is
not ready — there is no other sentence for it.

### Built

| Capability | What it is |
|---|---|
| `emit` | the outbound half — one IR to React, Next, Svelte, Vue and the served page |
| `golem` | the proposer seam — provider as a registry entry |
| `kernel` | the brain that proves — IR types, parser, repair, evaluator |
| `ledger` | the book that remembers — canonical format, append-only store, version DAG |
| `mac` | the first shipped artifact — a real macOS app |
| `morph` | a second prompt reshapes the app without discarding the work |
| `scale` | taste as a type — typed scale into the IR |
| `ship` | sync, one-click deploy, the paid tier |

### Demos

| Noun | Proves | URL | Built |
|---|---|---|---|
| The served pages | `kernel` | http://127.0.0.1:8011/bin/site/ | 2026-07-31 23:11 |
| The workbench | `workspace` | http://127.0.0.1:8011/bin/dom.html?selftest | 2026-08-01 03:21 |
| The served runtime | `kernel` | http://127.0.0.1:8011/bin/kernel.js | 2026-08-01 03:12 |

_NOT PROVEN: anything absent from this page — public hosting, accounts
and billing among it. The record register and the state register are
internal; sales speaks to built and demo only._