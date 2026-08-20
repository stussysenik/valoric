# Document Model — Tasks

## Goal
Implement the document block model in the IR: `TextKind` enum, `NText.kind` field,
`NDivider` primitive, `ListKind` style key, `.valoric` format contract, and `doc.json`
corpus archetype. Every new type round-trips and renders a frame.

## Tasks

### 1. Add `TextKind` and extend `NText`
- Add `enum TextKind { TxPara; TxH1; TxH2; TxH3; TxQuote; TxCode; }` to `kernel/ir/Ir.hx`.
- Add `kind: TextKind = TxPara` to `NText`.
- Update `Ser.hx`: emit `kind` only when not `TxPara`; wire spelling is the lowercased
  constructor name minus `Tx` (`para`, `h1`, `h2`, `h3`, `quote`, `code`).
- Update `Parse.hx`: read `kind` string → `TextKind`; absent → `TxPara`.
- **Gate**: `Parse.app(Ser.ser(app)) == app` for an `App` with every `TextKind`.

### 2. Add `NDivider`
- Add `NDivider` to `enum NodeKind` in `kernel/ir/Ir.hx`.
- Update `Ser.hx` and `Parse.hx` for the new constructor.
- Update `Project.hx` `lay()` and `paint()`: divider renders as `contentWidth × 1`
  hairline; wireframe renders as a hairline rect with a "div" mark.
- Update `Emit` (and every target row) to walk `NDivider` — the exhaustive match
  detector enforces this at compile time.
- **Gate**: `Emit` compiles with no default branch; divider round-trips.

### 3. Add `ListKind` style key
- Add `enum ListKind { LBullet; LNumber; }` to `kernel/ir/Ir.hx`.
- Add `list: Null<ListKind>` to `Style` (in `kernel/scale/Scale.hx`).
- Update `Project.hx` `paint()`: when a stack's `style.list` is set, prefix each kid
  with its marker glyph (`•` or `N.`) and indent the body.
- **Gate**: bullet and numbered lists render markers and round-trip.

### 4. .valoric format contract
- Document the format in `kernel/ir/Ser.hx` header comment: extension, encoding, schema
  version, top-level shape, round-trip invariant.
- Add a test `kernel/tests/TestDoc.hx` that builds a document `App` containing every v0
  block, asserts `Parse.app(Ser.ser(app))` structural equality, and asserts double-ser
  byte-identity.
- **Gate**: `haxe -cp kernel --run TestDoc` prints exit 0.

### 5. Corpus archetype `doc.json`
- Add `kernel/corpus/doc.json` demonstrating every v0 block in a single page.
- Add its provenance line to `kernel/corpus/PROVENANCE.md`.
- Add a `sync.tests.Seed` case for `doc.json` (or extend the existing seed helper).
- **Gate**: seeded creation round-trips and renders a frame.

### 6. Wireframe + inspector consistency
- Confirm `NDivider` renders correctly in wireframe mode (consistent with `NText`).
- Confirm the inspector shows `TextKind` and `ListKind` where relevant (read-only in v0;
  editing is `doc-editor`'s job).
- **Gate**: `verify_canvas.sh` document page renders without throwing.

## Done when
- [ ] `TextKind` + `NText.kind` + round-trip green
- [ ] `NDivider` + render + exhaustive `Emit` green
- [ ] `ListKind` + marker render green
- [ ] `TestDoc` round-trip + byte-stability green
- [ ] `doc.json` archetype seeds and renders
- [ ] `verify_canvas.sh` green over the document page
