# Proposal: Document Model

## Problem
Valoric's IR describes apps — stacks, text, buttons, inputs, grids, images. It has no
notion of a *document*: a block-based, editorial creation like a Notion page. The corpus
has `desk`, `feed`, `board` — all app-shaped. There is no `doc`. A user cannot create, save,
open, or serve a rich-text document the way she creates a todo list.

## Proposal
Add a document block model to the IR. A document is a *profile* over the existing IR — its
root is a vertical stack of blocks — so no new top-level wrapper is introduced. The change
enriches `NText` with a closed `TextKind` enum (heading levels, quote, code), adds one new
leaf primitive `NDivider`, and defines how lists and other blocks compose from existing
nodes. The `.valoric` file format is the canonical serialization of `App` (already
implemented by `Ser.hx`); this spec documents it as a contract and adds a round-trip gate.

A corpus archetype `doc.json` seeds a document creation. Documents are first-class
creations in the store, openable and servable like any other.

## Scope
- **In**: `TextKind` enum, `NText.kind` field, `NDivider` NodeKind, block taxonomy mapping,
  `.valoric` format contract, `doc.json` corpus archetype, round-trip + render gates.
- **Out**: the document *editor* surface (change `doc-editor`), the file *open/load* flow
  (change `doc-store`), document *serving* (change `doc-runtime`), databases, toggles,
  callouts, embeds (v1 block model is text + lists + divider + image + table).

## Decisions
- D1 (Haxe, agreed): all types in Haxe.
- D108 (IR timeless): `Emit` must walk every new constructor — the detector is its
  exhaustive match with no default branch.
- D53 (closed lexicon): new names enter by decision; `TextKind` constructors are added
  to the closed set.
- D40 (everything is a block): document blocks use the same component library as chrome.
