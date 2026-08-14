# corpus provenance

D109: an archetype is a structural claim about what parts an application has,
distilled from **observable convention, published standards, or our own accepted
output** — never a competitor's corpus and never a customer's private data. Every
document in this directory names its source here or it does not ship.

The IR has no provenance field and must not grow one: a document describes a
creation, not the creation's paperwork, and a kernel type added to carry this
would be a type shipping beside the thing that wanted it (D108). The register is
therefore a sidecar, and `kernel/verify_corpus.sh` asserts every `*.json` in this
directory has a row below.

## The archetype set

Ten names, ten *structures*. Two archetypes that differ only in copy are one
archetype, so the register states the structural claim, not the vertical: `board`
covers a comic shop's pull list and a restaurant's prep board because the parts
are the same and only the parameter values differ.

The gates no longer bind a list of names. `tests.Parity.corpus()` reads this
directory, and `tests.TestCorpus`, `tests.Emitted` and the parity golden are
three renderings of that one read — so **every** `*.json` here is round-tripped,
evaluated, page-counted, serialized into `kernel/tests/golden/parity.txt` and
emitted to every registered target. The split below is what a document *claims*,
not what a gate covers.

| Archetype | Structural claim | Provenance |
|---|---|---|
| `board` | Work in named lanes: a fixed-column grid, each lane its own collection, items appended to the first lane and dropped from it. The only document holding `grid`. | Observable convention — the two-lane work board is ubiquitous public practice. Authored here; no competitor corpus consulted, no private data. |
| `feed` | Dated entries under a router: a screen set of two, a repeater over records carrying an author and a body. | Observable convention — the reverse-chronological entry list as it appears in ordinary published practice. Authored here. |
| `gallery` | Captioned images with no controls: one collection, one repeater, zero actions. The only document that shows a page whose whole content is data. | Observable convention — the captioned image grid. Authored here. |
| `menu` | Sectioned listing under a router: three screens, a repeater with a label per row. | Observable convention — a priced sectional listing, the shape a printed menu or price list has had for a century. Authored here. |
| `desk` | A row corrected in place: one collection, a repeater, and controls inside the row that write a named field of *that* row to a stated value. The only document holding `patch`, and the only one whose write addresses a place inside a value (list → row → field) instead of replacing a cell. | Observable convention — a day's appointment list whose rows carry a state a front desk changes, ordinary public practice wherever bookings are kept. Authored here; no competitor corpus consulted, no private data. |
| `queue` | A row relocated between collections with its identity and fields intact: two lists, a control that moves one row out of the first and into the second, and a control that returns it. The only document holding `move` — every other collection change here creates or destroys a row, this one only changes which list holds it. | Observable convention — the waiting/served queue as any counter, workshop, or clinic keeps it. Authored here; no competitor corpus consulted, no private data. |
| `stock` | A collection written on one screen and read on another: a router of two, an intake screen holding a draft field and an append, a listing screen holding the repeater over the same collection. The only document where a press on one route changes what a different route shows, and the only repeater carrying a numeric field beside a string one. | Observable convention — a stock or inventory listing with a separate intake page, ordinary public practice in any shop that counts what is on the shelf. Authored here; no competitor corpus consulted, no private data. |
| `commerce` | A storefront under a router: a product grid (repeater over a priced collection, per-row image/name/price), an add-to-cart control per row that appends the row's fields to a cart list, a cart screen repeating over that list with a drop control per row, and a nav that sets the router and reads the live item count. The only document holding `append`, `drop` and a `set`-router together, and the only one whose nav value is a derived cell. | Observable convention — the storefront as every public commerce template states it: browsable catalogue, per-item add, mutable cart with line removal. Authored here; no competitor corpus consulted, no private data. |
| `cart` | Quantity typed as text becomes arithmetic: a typed field read into a number, multiplied by a unit price, offset against a threshold and a flat charge, with a fixed option set toggled by written key rather than by pressed row. The only document holding `read-int`, `*`, `+`, `-` or a literal inside a derived cell, and the only one whose write addresses a named item (`key`) instead of the row it stands in. | Observable convention — the order line: quantity × unit price → line total → amount due, the structure every published invoice model states (EN 16931's line-item terms are one rendering of it). Authored here; no competitor corpus consulted, no private data. |
| `split` | One amount divided across a party, with the part that will not divide named rather than hidden: a whole-number share and its remainder derived from the same two cells, a preset row that rewrites the amount, and a control that changes the divisor. The only document holding `/` or `%`. | Observable convention — the even split as any group of people does it at a table, and the remainder rule every published currency-rounding guidance states: divide, then say who carries the odd unit. Authored here; no competitor corpus consulted, no private data. |
| `todos` | A single collection edited in place: append from a draft field, toggle a record field, drop by row key. The only document holding `toggle`. (`desk` holds the other row-scoped path.) | Our own accepted output — the document `kernel/verify_corpus.sh`'s `tests.TestTodos` leg has gated since wave 4. |

## The rest of the directory — documents, not archetypes

These are gate fixtures and demo documents. They are listed because the rule is
that every file here names a source, not only the eight.

| Document | What it is | Provenance |
|---|---|---|
| `brand` | An editorial one-pager; the Face Law's margin rules exercised. | Our own accepted output. |
| `cargo` | A Cargo-class site, the target class named in memory as the judged artifact. | Observable convention — the single-column editorial site. Authored here. |
| `clock` | The smallest document that ticks; embedded by `exe.sh` as a resource. | Our own accepted output. |
| `field` | The page `tests.TestSite` pins by checksum (`8403 bytes, sum 550432585`). | Our own accepted output. |
| `studio` | The largest document in the tree; the parser's breadth fixture. | Our own accepted output. |
| `tracker` | A numeric document; derived cells and arithmetic. | Our own accepted output. |

## The section set — what parts a *page* has

`kernel/corpus/sect/` holds part-sized documents. Each is a complete `App` whose
root is one `stack`, so it reaches every gate a whole document does; the claim it
makes is about a **page**, not an application: what parts a page has once it has
this band. A section names no `screen` — a part of a page is not a router — and
every style role in it is achromatic (`ink-*`, `paper-*`), so a fresh page is
black and white because that is what the archetypes say, not because a mode is
switched (D127: colour arrives when a parameter is written).

Two sections differing only in copy are one section. `hero` covers a comic shop
and a restaurant for the same reason `board` does.

| Section | Structural claim | Provenance |
|---|---|---|
| `sect/hero` | A page opens by naming itself: a heading, one line saying what it is, and one line of standing fact. Static — no cell, no edge, no action. | Observable convention — the opening band of an ordinary published page. Authored here; no competitor corpus consulted, no private data. |
| `sect/feat` | A page states its parts as a repeated pair: one collection of records, one repeater, a name and a note per row. The smallest document that repeats. | Observable convention — the named-parts band as it appears in ordinary public practice. Authored here; no competitor corpus consulted, no private data. |
| `sect/price` | The same repetition carrying a rate beside a tier: one collection, one repeater, two bound fields laid across the row rather than down it. Differs from `sect/feat` in axis and in what the second field means, not in copy. | Observable convention — the tier-and-rate listing every published price list states. Authored here; no competitor corpus consulted, no private data. |
| `sect/hours` | A page states when it is open as an exhaustive cycle: one collection of seven records, one repeater, a day beside a span laid across the row. The only section whose collection is *complete* — a day the place is shut is a row carrying `Closed` in the same field a span occupies, never a row left out — so the reader can tell "shut on Sunday" from "Sunday not stated". | Observable convention — the posted opening-hours notice, a public fixture of any shop door and the shape ISO 8601's day-of-week ordering states. Authored here; no competitor corpus consulted, no private data. |
| `sect/foot` | A page closes by saying how to reach it: the address and the standing line, at the tightest gap on the page. Static. | Observable convention — the closing band of an ordinary published page. Authored here; no competitor corpus consulted, no private data. |
| `sect/wp` | A studio's opening spread: a wordmark, a one-line tagline, a text nav, and a named sub-section with its own lede. Static — no cell, no edge, no action. Differs from `sect/hero` in that it carries a second headed band (a named section and its lede) above the fold. | Observable convention — the studio/agency opening spread as it appears in ordinary published practice. Authored here; no competitor corpus consulted, no private data. |

## What is not here, and why it is not an oversight

No entry cites a named company, product, or template marketplace. D109's refusal
is not a licensing footnote — an archetype copied from a competitor's corpus is a
theme, and a theme served unmodified is what the Face Law refuses. The structural
claims above are the parts an application has; the parameter values that make one
a comic shop and another a restaurant are the user's, not ours.

Two shapes were attempted while authoring `queue` and `desk` and are absent
because the IR cannot carry them, not because they were unwanted. Both are
kernel matters and neither is patched here.

- **An ordered move does not round-trip.** `Ser.actJson` writes `before` on a
  move whenever it is non-null, but `Parse` allows only `["a", "from", "key",
  "to"]` on that object and refuses `before` as an unknown key. Any document
  stating where a moved row lands therefore fails the round-trip gate on the
  commit that adds it. `queue` states no landing neighbour for this reason.
- **A move cannot name the row it stands in.** `ADrop` takes its key as an
  expression, so a drop control inside a repeater resolves `.key` from the
  pressed row; `AMove` takes a literal `String`, so a move control inside a
  repeater would move the same row from every row. `queue`'s two controls
  therefore stand outside the repeaters and name their row by written key,
  which is the shape the IR permits and not the shape the archetype wants.
