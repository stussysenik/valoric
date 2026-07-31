# Proposal: morph — a second prompt reshapes the app without discarding the work

> **Language: Haxe 4.3.x — D1 agreed. Depends on: kernel (built, gate-green),
> ledger (built, gate-green), golem (spec written 2026-07-30).** Source material:
> `reference/ir-experiment` (Nim, M5) already implements this; it is a port, not an
> invention. Evidence: `DOCS/2026-07-30-audit.md`.

## Why

This is the moat, stated as the only claim a user can feel:

> **Changing your mind does not cost you what you already did.**

Every competitor — v0, Lovable, Magic Patterns — regenerates **files**. Regenerating
files destroys runtime state: ask for "add a notes screen" and the boxes you ticked and
the text you typed are gone. They cannot fix this without abandoning "here is your
Next.js repo," which is their distribution advantage. We regenerate a **document** and
remount, carrying overlapping state forward. The property is a consequence of the
artifact being an interpreted IR rather than emitted source, so it is structurally ours
and structurally not theirs.

Without morph there is no reason to come here. Code quality is not a differentiator —
v0 dedupes, typechecks, opens PRs, and deploys. Verified 2026-07-30.

## What Changes

**Mount versus remount.** The first generation mounts: the document becomes the app and
state starts at each cell's `init`. A later generation **remounts**: the new document
becomes the app, and every cell whose id survives and whose type is unchanged keeps its
current value instead of returning to `init`. A cell that is absent in the new document
is dropped. A cell that is new starts at `init`. A cell whose id survives but whose type
changed starts at `init` — a value cannot be reinterpreted across types, and silently
coercing one is how data corrupts.

**Survival is computed, not guessed.** `Ir.eqTy` already decides type identity
structurally (field order is not meaning). Survival is exactly: id present in both, and
`eqTy(old, new)`. Nothing heuristic, nothing statistical.

**Morph is a ledger event.** The reshape appends through `Ops.applyOp` like every other
write, so undo returns the previous document *and* the previous values. A morph a user
dislikes is one undo, not a regeneration.

**Refusal still rules.** The new document faces gate 1 and gate 2 before any state is
carried. A refused morph leaves the running app untouched — the user's work is never at
risk from a bad proposal.

## Open question

Does `ship`/time-to-URL land before or after the grammar grows to express screens?
Holder: user. Both are required; this reorders two waves. Recorded rather than
silently picked.
