# Proposal: body

> **Language: Haxe + sh (D1 agreed 2026-07-26; tooling law).**
> Depends on: `ship`. Touches every record the factory keeps.

## Why

The factory keeps its memory in nine places: `DOCS/VALORIC.mdx`,
`DOCS/FACTORY.md`, `DOCS/DECISIONS.md`, `DOCS/READINGS.md`,
`tasks/state.json`, `tasks/session.log`, `tasks/lessons.md`,
`openspec/changes/*`, and `README.md`. Every session pays to reconstruct where
it is by reading several of them, a fact can be true in one and stale in
another, and nothing in the pile can be shown to a person who is not building
it. `CLAUDE.md` already names the failure class: the board is derived, so a
derivation bug reports fiction as state — brand-new work as the stalest thing
in the queue.

Rails is the reference because the coherence was never in the tooling: it was
one obvious place for each thing, so a newcomer's guess was right. The
written-first companies (Stripe, Linear, Shopify, Netflix, Airbnb) reach the
same result from the other side — the document *is* the interface, so keeping
it true is the work rather than overhead on the work. Both give the same rule:
**one body, many renderings.** That law is already load-bearing in this repo
for build tooling — `README.md`'s live regions, `status.sh`'s board and the
rundown check are three renderings of `tasks/Readme.hx`. This change extends
it from numbers to the whole body.

The compounding is the point. Today a new change adds a folder nobody reads,
a log line nobody folds in, and a capability nobody outside the repo can see.
Under one body a new change adds one line to each register and **every**
rendering updates for free — the board, the README, the sales page, the demo
index. Each new thing tightens the net instead of widening the pile.

And there is a revenue seam here, which is why it is not documentation
housekeeping. A salesperson cannot record a Loom over a folder of HTML files.
They can record one over a live URL that the body itself certifies as built
today. Making that certification mechanical is the difference between a demo
that survives contact with a customer and one that quietly rots.

## What Changes

- **Four registers, one home each.** Every fact belongs to exactly one:
  `direction` (what we build and why), `record` (what was decided or learned,
  append-only and dated), `state` (what is true now — derived, never
  authored), `demo` (what can be shown — built artifacts with URLs). A fact
  living in two registers is the defect this removes; it is canon 4's one
  name per concept applied to prose.
- **`DOCS/VALORIC.mdx` becomes the body.** It stays the single consulted
  source and gains typed regions carrying the four registers. Every other
  record is either folded into it or is a rendering of it.
- **Derived is never authored.** Numbers reach the body through
  `tasks/Body.hx` in the `Readme.hx` idiom. A hand-typed count is a lint
  failure, so nobody maintains one and nothing drifts.
- **Capability status is closed and enforced**: `built | specced | open`.
  Sales may speak only to `built`, and the lint is what makes that boundary
  safe to hand to someone who was not in the room.
- **Displayed means ready, extended to the body** (D44). A demo is listed
  only when it is built, reachable, and fresh; a stale or missing artifact
  fails the gate rather than shipping a dead link into a customer call.
- **`DOCS/lint.sh` + `tasks/Body.hx`** — sh orchestrates, Haxe computes, per
  the tooling law. Wired into root `verify.sh`.
- **Three renderings from the one body**: the board (`status.sh`), the
  README's live regions, and `DOCS/SALES.md` — direction and demo registers
  only, record register hidden, no unbuilt capability reachable.

## Non-Goals

- A documentation site, a static-site generator, or a new tool. The body is
  MDX read in the repo and rendered by what already exists.
- Rewriting history. `session.log`, `DECISIONS.md` and `READINGS.md` keep
  their formats; they become sources the body folds, not files that move.
- Marketing copy. The body carries direction and evidence in the neutral
  voice the Face Law already fixes. Sales narrates over real artifacts; the
  body never narrates for them.
