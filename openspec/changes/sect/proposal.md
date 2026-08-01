# Proposal: sect — sections as documents, pages built one section at a time

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`,
> `golem-proposer`), `summon` (the `golem` command and its three phases),
> `emit`. Proposal + spec + tasks.
> Origin: PM/QA direction 2026-08-01 — "black-and-white wireframe sections",
> generate a section, then another section.

## Why

A creation today arrives whole or not at all. `golem` asks for an application
and the model answers with a document; the two gates dispose of it; one accept
is one ledger step. That is the right loop and the wrong grain. The thing a
person building a small-business site actually does is **add a hero, then
features, then pricing, then a footer** — four asks, four accepts, four
reversible steps — and the corpus has no vocabulary for the parts, only for
the wholes. Sixteen archetypes state what an *application* is made of; nothing
states what a *page* is made of.

Two consequences, both measured rather than felt:

1. **Every ask is all-or-nothing.** `golem/Golem.hx:241` builds its shots from
   two whole documents (`todos.json`, `tracker.json`), so the smallest unit the
   proposer has ever seen is an application. A person who wants one more band
   on an existing page must re-ask for the whole page and accept a document
   that replaces their work.
2. **The corpus has no part-sized entry.** `kernel/corpus/` holds sixteen
   documents and `PROVENANCE.md` names them as ten structural claims about
   applications. `brand.json` contains a hero and an index and a contact line —
   the parts exist, welded into one root, reachable by nothing.

## What Changes

**A section is a document.** No new kernel type, no new file format, no
sidecar: `kernel/corpus/sect/hero.json` is a complete, valid `App` whose root
is one `NStack`. It parses through `Ir.parse`, serializes through `Ser`,
evaluates, emits to every registered target, and round-trips in
`parity.txt` — because it is exactly the thing those gates already read. This
is D108 held honestly: the part-sized creation needed **zero** kernel surface,
so it gets zero.

**One read, one more level.** `tests.Parity.corpus()` is the single home of the
corpus list (`kernel/tests/Parity.hx:75-89`) and its three renderings —
`Parity`, `tests.Emitted`, `tests.TestCorpus` — inherit whatever it returns. It
grows to read one level of subdirectory and returns `sect/hero` alongside
`brand`. Nothing else in the tree learns that sections exist.

**Welding is a total function over two documents.** `Sect.weld(host, guest,
at)` returns a new `App` or a named refusal. Cells union, edges union, the
guest's root is inserted into the host's root kids at `at`. An id that exists
in both is a refusal by name (`weld: cell "proj" exists in both`), never a
silent rename and never a throw — D105, so the mid-weld state is a value the
face can render.

**The ask is section-shaped.** The `golem` command's three phases are unchanged
(idle, waiting, holding). What changes is what the proposer is asked for and
what an accept does: the shots are `sect/*` documents rather than whole apps,
the prompt carries the standing document so the proposal is a part that fits
it, and an ACCEPTED proposal is welded onto the standing root as **one**
reversible ledger step. Four asks build a page; four undos take it apart in
reverse.

**Black-and-white is the corpus, not a mode.** The section documents carry
`ink-*` / `paper-*` roles only. A wireframe is what you get because that is
what the archetypes say, so there is no wireframe toggle to build, and colour
arrives when a parameter is written (D127), not when a mode is switched.

## What This Does Not Do

- No new node kind, no new action, no new cell type. If a section needs one,
  **stop and report** — a kernel type shipping beside the thing that wanted it
  is D108's exact failure.
- No template picker, no vertical-specific sections. `hero` covers a comic
  shop and a restaurant; two sections that differ only in copy are one section
  (D109, restated from the archetype register).
- No layout intelligence. Welding appends at an index. Where a section goes is
  the person's act, through the existing drag.

## Open questions

- **Q-sect-1 (2026-08-01, user to close): two new lexicon words.** `sect` (the
  noun: the directory, the module, the change) and `weld` (the verb: the merge).
  D53 admits a word by decision, never per feature. Both pass the bare-word
  grep today (`rg -w sect`, `rg -w weld` return nothing in tracked source). If
  either is refused, name the replacement before task 3 opens.
