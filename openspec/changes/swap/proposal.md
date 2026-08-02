# Proposal: swap — interchangeable systems, one surface

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`),
> `emit`, `scale`, `canvas`, `workspace`. Proposal + specs + tasks.
> Origin: PM/QA direction 2026-08-01 — "the product is one and only",
> "lean into the right data structures", "for each of the app you were
> supposed to be already in the live-visual builder", "what would happen if
> your app had interchangeable systems", "switching out css styling and such".

## Why

Four complaints, one cause.

**1. The emitted code is div-and-span soup.** `kernel/emit/targets/Svelte.hx:112`
answers `<span>` for every text node and a `<div style="display:flex">` for
every stack, because that is all a node says about itself. `NText(content)`
carries bytes; nothing carries *what the bytes are*. A comic shop's name and a
comic's title are the same constructor with different strings, so no walk —
however well written — can answer `<h1>` for one and `<li>` for the other. The
emitter is not being lazy: **the information is not in the tree.**

**2. There is no place for a stylesheet.** With no name on a node there is no
class to write, so style has exactly one seat: the `style` attribute. Every
emitted document therefore carries its declarations inline, and the question
"which styling convention does Valoric use" has no answer because the product
has never had a second option to be interchangeable *with*.

**3. There are two GUIs, and the wrong one is the front door.** `run/main.js`
mounts an emitted unit beside a `<pre>` of its source, picked from a horizontal
strip of thirty-seven buttons (`run/index.html:11`). `ui/Shell.hx` is the live
visual builder — Design, Logic, Motion, canvas, layers, inspector. A person
looking at a creation is in the first one, which cannot edit anything. The
builder can open exactly two documents, both hardcoded resources
(`ui/Shell.hx:2621`, `:3008`); the other thirty-five are reachable only from the
viewer that cannot edit them.

**4. Deployment is not modelled at all.** `Target.tree()` exists on the
interface (`kernel/emit/Target.hx:70`) and every implementation returns one
file, so the "project" a creation compiles to is a single component with no
project around it and nowhere for a host's config to go.

The common cause: **the compiler has one registry where it needs three, and one
of them has no key to sort by.** Framework is a registry today
(`Target.registry()`). Styling and deploy are not registries at all. And the
key every one of them needs — what a node *is* — does not exist.

## What Changes

**A node carries a `role`.** One row of `(name, type, domain, value)` on a node,
exactly as the Parametric Law says every property is: a name from the closed
lexicon, a declared domain, a value. No new `NodeKind`, no new constructor, no
widening of the primitive set — `role` is a parameter beside `style` and `pos`,
which is why it costs the grammar one word list and not one case per target.

With it, three registries become possible and orthogonal:

| Registry | Rows today | What a row answers |
|---|---|---|
| **frame** (exists) | react, next, svelte, vue, html | the component language |
| **skin** (new) | inline, sheet, util | where a declaration lives |
| **ship** (new) | static, node | what a host needs beside the project |

A creation names one row of each. The walk in `Emit.hx` does not learn a single
one of their names: `skin` and `ship` are handed to the target the way `Target`
is handed to the walk, so the three multiply without any of them branching on
another. Five frames × three skins is fifteen renderings from one document and
zero new cases.

**And one surface.** The Shell's left pane becomes a single nested list —
creations, the files of the selected creation, the nodes of the selected file,
the parameters of the selected node — one row shape at every depth, one
selection value. Selecting a creation *mounts it in the builder*, live and
editable, because `Shell.mount(d: App, ...)` (`ui/Shell.hx:903`) already takes
any document and only the hardcoded resource beside it made that impossible.
Peel-the-onion is not a second view; it is depth in this list, and the code pane
renders whatever row is selected. `run/` stops being an application and becomes
the gate it was written as (Q-emit-1: emitted units mount and run).

## What This Is Not

- **Not a theme system.** A skin is where a declaration is *written*, never what
  it says. `Scale` remains the single source of every value; `sheet` and `util`
  render the same tokens into a class and a utility name respectively. A skin
  that can express a value `Scale` cannot is the defect, not the feature.
- **Not a new kernel type.** If `role` cannot be carried as a parameter, the
  change **stops and reports** rather than adding a `NodeKind` (Primitive Law).
- **Not Angular.** `frame` gains no row in this change. Five rows already prove
  the interface; a sixth added beside the machinery that wanted it is exactly
  the failure D108 names.
