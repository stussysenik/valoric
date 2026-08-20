# Spec: swap-skin — where a declaration lives, as a registry

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `swap-role`, `scale`,
> `emit`. Touches `kernel/emit/Skin.hx` (new), `kernel/emit/skins/*.hx` (new),
> `kernel/emit/Registry.hx`, `kernel/emit/Target.hx`,
> `kernel/emit/targets/Web.hx`.

A frame decides the component language. A skin decides where a declaration is
written. They are orthogonal, and today the second one does not exist: `Web`
writes `style="…"` because a node has no name to hang a class on, so the product
has one styling convention by accident rather than by choice.

`role` gives every node a name. A skin is then a second registry, and the
product's answer to "which styling convention" becomes a row the user picks
rather than a decision welded into five files.

**The value is never the skin's.** `Scale` remains the single source of every
number, colour and rank. A skin renders the same token three ways; a skin that
can express a value `Scale` cannot has become a theme, which the Face Law
refuses.

## ADDED Requirements

### Requirement: Skin is an interface with a registry, orthogonal to the frame
`kernel/emit/Skin.hx` SHALL declare an interface answering, for one node, its
attribute text and, for the project, any stylesheet units it requires.
`Registry` SHALL list the rows `inline`, `sheet`, `util`. `Emit.app` SHALL take
`(t: Target, k: Skin)` and pass the skin to the target's seats; `Emit` SHALL NOT
name a skin, and a `Target` implementation SHALL NOT name one either. Frames ×
skins SHALL compose without a case in either: five frames and three skins are
fifteen renderings and zero new branches.

#### Scenario: A skin is added without touching a target
- **GIVEN** a fourth skin row registered in `Registry`
- **WHEN** `kernel/` is compiled
- **THEN** no file under `kernel/emit/targets/` changes, and every frame emits through the new skin

#### Scenario: The walk holds no skin name
- **GIVEN** `kernel/emit/Emit.hx` after this change
- **WHEN** `grep -c "inline\|sheet\|util" kernel/emit/Emit.hx` is run
- **THEN** the count is 0

### Requirement: The three skins render one token set three ways
- `inline` SHALL write the declaration block into the element's `style`
  attribute — the bytes emitted today, so it is the identity row and the
  goldens hold.
- `sheet` SHALL write one class per distinct `(role, style)` pair, emit the
  declarations into a stylesheet `Unit`, and reference it from the project.
  Class names SHALL be derived from the role and SHALL be stable across runs:
  equal documents emit equal class names.
- `util` SHALL write one utility class per set property, from a table that is a
  function of `Scale` and not of the document: the same bytes beside every
  project, so a host serves one copy. (Two corrections, both measured. *Per
  declaration* is unimplementable at the `border` shorthand — `rule-hair` beside
  `tint-blue-40` would resolve to whichever rule the sheet wrote last and lose
  the other half — so the grain is the property, and `border` is one class over
  the pair. *No stylesheet of its own* would leave every emitted page wearing
  classes nothing defines, which is the used-but-undefined failure the `sheet`
  gate already names; what the row must not do is derive the sheet from the
  document, and that is what is gated.)

Every skin SHALL produce a document whose computed style is identical to
`inline`'s for the same node. A skin that changes what a node *looks like* is
the defect.

#### Scenario: Three skins, one appearance
- **GIVEN** `kernel/corpus/brand.json` emitted through `inline`, `sheet` and `util` on the `html` frame
- **WHEN** each is loaded headless and every node's computed style is dumped
- **THEN** the three dumps are byte-identical

#### Scenario: sheet emits a stylesheet unit and no style attribute
- **GIVEN** `kernel/corpus/brand.json` emitted through the `svelte` frame with skin `sheet`
- **WHEN** the project's units are listed
- **THEN** one unit ends `.css`, and no unit contains the text `style="`

#### Scenario: Class names are a function of the document
- **GIVEN** the same document emitted twice through `sheet`, in two processes
- **WHEN** the units are compared
- **THEN** they are byte-identical

### Requirement: The frame and skin a creation uses are its own parameters
A creation SHALL carry its frame and skin as named parameters, switchable
without re-generating the document — the same tree emitted again. The Shell
SHALL expose them as rows under the creation in the one list, never as a
segmented control in a corner.

#### Scenario: Switching skin does not re-run the proposer
- **GIVEN** a creation standing at frame `svelte`, skin `inline`
- **WHEN** the skin row `sheet` is selected
- **THEN** the code pane shows the stylesheet unit, the ledger records one parameter write, and no provider call is made
