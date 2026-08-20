# doc Specification

## Purpose
A Notion-style block document is a first-class creation type. A document IS an IR `App`
whose root is a vertical stack (`NStack(DV)`) of blocks. This spec defines the block
taxonomy, the IR types that carry it, the `.valoric` file-format contract, and the corpus
archetype. The document editor (change `doc-editor`), the open/load flow (change
`doc-store`), and document serving (change `doc-runtime`) are out of scope — they read
the types this spec defines.

## Requirements

### Requirement: Document root
An `App` SHALL be representable as a document when its `root` is an `NStack(DV)` whose
children are document blocks (text, list, divider, image, table). No new top-level
wrapper node is introduced — document-ness is a profile over the existing IR, not a new
`App` constructor. A document with zero blocks is a valid empty document (an `NStack`
with `kids == []`).

#### Scenario: Empty document compiles
- **WHEN** an `App` has `root: NStack(DV, Between, [])`
- **THEN** `Parse.roundtrip(app)` succeeds and `Project.project(rt, ...)` renders an empty page frame

#### Scenario: Document with mixed blocks compiles
- **WHEN** an `App` root's children include `NText`, `NDivider`, `NImg`, and `NGrid`
- **THEN** every target row in `Target.registry()` walks every node kind without a default branch

### Requirement: Text block kinds
`NText` SHALL carry a `kind: TextKind` field that distinguishes a paragraph from a
heading, quote, or code block. The default is `TxPara`, so every document written before
this field existed carries the bytes it carried then (`Ser` omits the default).

```haxe
enum TextKind { TxPara; TxH1; TxH2; TxH3; TxQuote; TxCode; }
```

```haxe
NText(content: String, kind: TextKind = TxPara);
```

The wire spelling of `kind` is the lowercased enum constructor name without the `Tx`
prefix: `para`, `h1`, `h2`, `h3`, `quote`, `code`. `TxPara` is the default and is omitted
by `Ser`.

#### Scenario: Paragraph is the default
- **WHEN** a document holds `NText("hello")` with no `kind` field
- **THEN** `Ser` emits `{"content":"hello"}` (no `kind`), and `Parse` reads it back as `NText("hello", TxPara)`

#### Scenario: Heading serializes its kind
- **WHEN** a document holds `NText("Title", TxH1)`
- **THEN** `Ser` emits `{"content":"Title","kind":"h1"}` and `Parse` reads it back identically

#### Scenario: Exhaustive TextKind
- **WHEN** a new `TextKind` constructor is added
- **THEN** every `switch` over `TextKind` without a default branch fails to compile, and `TxPara` is the only default

### Requirement: Divider block
A divider is a horizontal rule separating blocks. It is a new leaf primitive:

```haxe
NDivider;
```

It carries no payload — it is a purely structural separator. It SHALL render as a 1px
hairline spanning the content column width. In wireframe mode it renders as a hairline
rectangle with a "div" mark (consistent with `NText`'s wireframe treatment).

#### Scenario: Divider is a leaf
- **WHEN** a document holds `NDivider`
- **THEN** it has zero children, zero hit region beyond its 1px line, and `lay()` returns a box `contentWidth × 1`

### Requirement: List blocks
A list is a vertical stack of items. Two list kinds exist, composed from existing nodes:

- **Bullet list**: `NStack(DV, Micro, kids)` where each kid is a list item.
- **Numbered list**: `NStack(DV, Micro, kids)` where each kid is a list item and the
  renderer prefixes each item with its 1-based index.

A list item is `NStack(DH, Micro, [marker, body])` where `marker` is a glyph (`•` for
bullet, `1.` for numbered) and `body` is an `NText` or nested list. List nesting is
achieved by making a list item's body an `NStack` containing another list — the existing
`NStack` recursion covers it; no new primitive is introduced.

A list's kind (bullet vs numbered) is carried on the `NStack`'s `style` field via a new
`ListKind` style key: `Style.list: Null<ListKind>` where
`enum ListKind { LBullet; LNumber; }`. Absence of the key means an ordinary stack (no
marker rendering). This reuses the existing `Style` extensibility and adds no new
`NodeKind` constructor.

#### Scenario: Bullet list renders markers
- **WHEN` a stack has `style.list == LBullet`
- **THEN** each item's marker glyph is `•` and the renderer indents the body

#### Scenario: Numbered list renders indices
- **WHEN** a stack has `style.list == LNumber`
- **THEN** each item's marker is its 1-based index followed by `.`

#### Scenario: Nested list compiles
- **WHEN** a list item's body contains another list `NStack`
- **THEN** `lay()` indents the nested stack and `Parse.roundtrip` preserves the nesting

### Requirement: Block taxonomy completeness
The v0 document block taxonomy SHALL cover: paragraph, heading (3 levels), quote, code,
bullet list, numbered list, divider, image, table. Every block maps to an existing or
newly-introduced IR constructor:

| Block | IR Constructor | New? |
|-------|---------------|------|
| Paragraph | `NText(_, TxPara)` | no (default) |
| Heading 1/2/3 | `NText(_, TxH1/TxH2/TxH3)` | no (field) |
| Quote | `NText(_, TxQuote)` | no (field) |
| Code | `NText(_, TxCode)` | no (field) |
| Bullet list | `NStack` with `style.list == LBullet` | no (style) |
| Numbered list | `NStack` with `style.list == LNumber` | no (style) |
| Divider | `NDivider` | **yes** |
| Image | `NImg(src, alt)` | no |
| Table | `NGrid(cols, gap, kids)` | no |

This taxonomy is the closed set. A block not in this table is unrepresentable.

#### Scenario: Every block renders a frame
- **WHEN** a document contains one of each block in the taxonomy
- **THEN** `Project.project(rt, null, w, h, m)` returns a non-empty `Frame` and does not throw

### Requirement: .valoric file format
A `.valoric` file IS the canonical JSON serialization of an `App` — the bytes `Ser.hx`
emits, already byte-stable per `kernel/canonical`. The format contract:

- Extension: `.valoric`.
- Encoding: UTF-8.
- Schema version: `App.v` (currently `0`).
- Top-level shape: `{"v":0,"cells":[...],"edges":[...],"root":{...}}`.
- A `.valoric` file SHALL round-trip: `Parse.app(Ser.ser(app)) == app`.
- The format is target-independent — the same file compiles to web, desktop, mobile.

`Ser` and `Parse` already exist; this requirement documents the contract and adds a gate
that asserts round-trip for every new type introduced by this spec.

#### Scenario: New types round-trip
- **WHEN** an `App` contains `NText(_, TxH1)`, `NDivider`, and a numbered list
- **THEN** `Parse.app(Ser.ser(app))` returns an `App` structurally equal to the input

#### Scenario: Byte stability
- **WHEN** the same `App` is serialized twice
- **THEN** the two byte strings are identical (RFC 8785-style canonical form)

### Requirement: Corpus archetype
`kernel/corpus/doc.json` SHALL seed a document creation. It demonstrates every v0 block
type in a single page. Its provenance is "Notion-style block taxonomy, distilled from
observable convention (Notion, Linear docs, MDX)". It is a theme-refusal: the archetype
serves unmodified has become the seed for `doc-editor` to render, not a shipped theme.

#### Scenario: Seed renders
- **WHEN** `sync.tests.Seed` writes `doc.json` to the store
- **THEN** the seeded creation's `App` round-trips and renders a frame

## Non-Goals
- Document editor surface (slash commands, keyboard, inline formatting) → change `doc-editor`.
- File open/load in the workbench (Adobe-style) → change `doc-store`.
- Serving documents as live URLs → change `doc-runtime`.
- Databases, toggles, callouts, embeds, page-in-page → v1+.
