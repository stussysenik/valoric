## ADDED Requirements

### Requirement: Composite types in the closed algebra
`Ty` SHALL gain exactly two composite constructors — `TList(of: Ty)` and
`TRec(fields: Array<Field>)` where `Field = {name: String, ty: Ty}` — and no
others. Record fields SHALL be canonically sorted by `name` ascending before
serialization, so two records with the same fields in different authoring order
serialize to identical bytes. Composite nesting depth SHALL be bounded by the
constant `MAX_DEPTH = 4`, counted as the number of composite constructors on any
root-to-leaf path. A document exceeding the bound SHALL be refused at gate 1
with a path-qualified message naming the depth and the bound.

#### Scenario: Record fields serialize in sorted order
- **GIVEN** a record type authored with fields `title`, `done`, `key`
- **WHEN** the document is serialized canonically
- **THEN** the fields appear in the order `done`, `key`, `title`, and a document authored with those same fields in any other order serializes to byte-identical output

#### Scenario: Depth bound refuses at gate 1
- **GIVEN** a type nesting five composite constructors on one path
- **WHEN** the document is parsed
- **THEN** gate 1 refuses with a message naming the path, the measured depth `5`, and the bound `4`, and no `App` is produced

#### Scenario: Depth exactly at the bound is accepted
- **GIVEN** a type nesting exactly four composite constructors on its deepest path
- **WHEN** the document is parsed
- **THEN** it parses, and the resulting `App` round-trips byte-identically

### Requirement: Values carry their type, with no sentinel state
`Val` SHALL gain `VList(of: Ty, items: Array<Val>)` and `VRec(fields: Map<String, Val>)`.
`VList` SHALL carry its element type so that `tyOf(v)` is total for every `Val`
including an empty list. No "unknown element type", null element type, or empty
-list sentinel SHALL be representable.

#### Scenario: Empty list still has a type
- **GIVEN** a `VList` with zero items and element type `TRec([{name: "key", ty: TStr}])`
- **WHEN** `tyOf` is called on it
- **THEN** it returns `TList(TRec([...]))` without inspecting any item, and never throws

#### Scenario: Element type mismatch refuses at gate 2
- **GIVEN** a `VList(of: TInt)` whose items include a `VStr`
- **WHEN** the document is checked
- **THEN** gate 2 refuses with a path-qualified message naming the offending item index, the declared element type, and the found type

### Requirement: Item identity is a key, never an index
A record used as an element of a `TList` SHALL carry a reserved field named
`key` of type `TStr`. Gate 2 SHALL refuse a list whose element type is a record
without a `key` field, and SHALL refuse a list containing two items with equal
`key` values. Keys SHALL be opaque to the algebra — no ordering, parsing, or
arithmetic meaning is assigned to a key's characters.

#### Scenario: List of keyless records refuses
- **GIVEN** a list whose element type is a record with fields `title`, `done` and no `key`
- **WHEN** gate 2 runs
- **THEN** it refuses with a message naming the list's path and the missing reserved field `key`

#### Scenario: Duplicate keys refuse
- **GIVEN** a list containing two items whose `key` fields are both `"a7"`
- **WHEN** gate 2 runs
- **THEN** it refuses with a message naming the list's path and the duplicated key, and names both item positions

#### Scenario: List order is meaning and is preserved
- **GIVEN** a list of three items with keys `c`, `a`, `b` in that authored order
- **WHEN** the document round-trips through serialization and parse
- **THEN** the items remain in the order `c`, `a`, `b` — keys SHALL NOT be sorted

### Requirement: Addressing into a collection is a closed path of key and field steps
The path grammar SHALL gain exactly two step kinds — `PKey(k: String)` selecting
a list item by its `key`, and `PField(name: String)` selecting a record field.
There SHALL be no index step. Resolving a path SHALL return an option; a `PKey`
naming an absent key SHALL resolve to none and SHALL NEVER fall back to a
position.

A step names a place *inside* a value and never the value it starts from, so a
path that travels — carried by an action, an op, or a refusal — SHALL be rooted:
`Path = {root: CellId, steps: Array<Step>}`. The root of every path is a cell,
the same address every other action names, so no second kind of origin enters
the algebra. Resolving a rooted path SHALL be a cell lookup followed by the
steps, and SHALL return none — never an exception — when the cell is absent.

#### Scenario: A path names the cell it starts at
- **GIVEN** a `Path` with root cell `todos` and steps `PKey("a7"), PField("done")`
- **WHEN** it is resolved against a runtime holding that cell
- **THEN** it yields the `done` field of item `a7`, and the same `Path` resolved against a runtime with no cell named `todos` yields none with no exception

#### Scenario: Key step resolves independent of position
- **GIVEN** a list with items keyed `a`, `b`, `c` and a path ending `PKey("c")`
- **WHEN** item `a` is dropped and the path is resolved again
- **THEN** the path still resolves to the same item `c`, unchanged

#### Scenario: Absent key resolves to none
- **GIVEN** a path ending `PKey("zz")` against a list with no such key
- **WHEN** the path is resolved
- **THEN** the result is none, no item is returned, and no exception is raised

#### Scenario: No index step exists in the algebra
- **WHEN** the path step enum is enumerated exhaustively
- **THEN** it contains only the step kinds carried before this change plus `PKey` and `PField`, and a compile-time exhaustiveness test proves no positional step constructor exists

### Requirement: One collection view constructor
`NodeKind` SHALL gain exactly one collection view — `NEach(src: CellId, kids: Array<ChildEntry>)`
— which renders its children once per item of the list held in `src`. Rendered
child node ids SHALL be scoped by the item's `key`, so identity is unique by
construction rather than by convention. `NEach` over an empty list SHALL render
zero children and SHALL NOT be an error.

#### Scenario: Repeater renders one subtree per item
- **GIVEN** an `NEach` whose source holds a list of three items and whose `kids` is a single `NText`
- **WHEN** the document is projected
- **THEN** three text nodes are rendered, in list order, and their node ids are distinct and each derived from its item's `key`

#### Scenario: Rendered ids are stable across reorder
- **GIVEN** a rendered repeater over items keyed `a`, `b`, `c`
- **WHEN** the items are reordered to `c`, `a`, `b`
- **THEN** each rendered node keeps the id it had before the reorder, and only the render order changes

#### Scenario: Empty list renders zero children
- **GIVEN** an `NEach` whose source holds an empty list
- **WHEN** the document is projected
- **THEN** zero children are rendered, no placeholder node exists, and the projection does not refuse

### Requirement: Edge sources widen to fields of the enclosing item
An edge's source SHALL be either a cell or a field of the enclosing repeater's
item. A field source outside any `NEach` SHALL be refused at gate 2 with a
path-qualified message. This extends canon 7 (`source → λ → view`) without
adding a second binding mechanism.

#### Scenario: Item field feeds a view inside the repeater
- **GIVEN** an `NEach` over records with a `title` field, containing an `NText` whose edge source is that field
- **WHEN** the document is evaluated
- **THEN** each rendered text shows its own item's `title`

#### Scenario: Item field outside a repeater refuses
- **GIVEN** an edge whose source is an item field but whose node has no enclosing `NEach`
- **WHEN** gate 2 runs
- **THEN** it refuses with a message naming the node's path and stating that the field source has no enclosing repeater

### Requirement: Collection actions are invertible and key-addressed
`ActionData` SHALL gain `AAppend(list: CellId, item: Val)`, `ADrop(list: CellId, key: String)`,
`APatch(path: Path, to: Val)`, and `AMove(from: CellId, to: CellId, key: String, before: Null<String>)`.
Every one SHALL be invertible from its own payload alone: `ADrop` SHALL carry
enough to restore the item and its position, and `AMove` SHALL carry the origin
list, the destination list, and the prior neighbour. `APatch`'s `Path` is the
rooted address defined above, so like every other action it names the cell it
writes; a patch whose root cell or whose steps do not resolve SHALL refuse and
append no op.

#### Scenario: Drop then invert restores byte-identical state
- **GIVEN** a list of three items and a recorded `ADrop` of the middle key
- **WHEN** the op is applied and then its inverse is applied
- **THEN** the resulting document is byte-identical to the document before the drop, including item order

#### Scenario: Cross-list move is exactly one op
- **GIVEN** two lists and an `AMove` of one key from the first to the second
- **WHEN** the action runs
- **THEN** exactly one `Op` is appended to the ledger, and no intermediate state exists in which the item belongs to neither list or to both

#### Scenario: Move of an absent key refuses
- **GIVEN** an `AMove` naming a key not present in the origin list
- **WHEN** the action runs
- **THEN** it refuses with a path-qualified message naming the origin list and the key, no `Op` is appended, and both lists are unchanged

### Requirement: Typing rules replace fixed λ signatures
`Fn` SHALL gain `FCount`, `FFilter(pred: Pred)`, `FSort(field: String, dir: Dir)`,
and `FProject(field: String)`. The fixed `sig(f)` SHALL be replaced by a total
`check(f: Fn, inn: Ty): Checked` returning either the output type or a refusal,
because the output type of these λs depends on the input type. `check` SHALL be
total over every `Fn` constructor and every `Ty`, with no exception path.

#### Scenario: Count over any list types to integer
- **GIVEN** `FCount` and an input type `TList(of: T)` for any `T`
- **WHEN** `check` runs
- **THEN** it returns `TInt`

#### Scenario: Projection of an absent field refuses
- **GIVEN** `FProject("colour")` and an input type `TList(of: TRec([{name: "title", ty: TStr}]))`
- **WHEN** `check` runs
- **THEN** it returns a refusal naming the missing field `colour` and listing the fields the record does carry

#### Scenario: Count over a non-list refuses
- **GIVEN** `FCount` and an input type `TInt`
- **WHEN** `check` runs
- **THEN** it returns a refusal naming the expected shape and the found type, and does not throw

### Requirement: A filter predicate widens the edge's dependency set
A `FFilter` predicate operand SHALL be either a literal or a cell. When it is a
cell, that cell SHALL join the edge's dependency set, and the topological order
SHALL consume the full dependency set — source cell **and** every predicate
cell. An evaluation order that reads a predicate cell after the edge it feeds
SHALL be a defect: the glitch-free law admits no intermediate frame.

#### Scenario: Predicate cell is a dependency, not a hidden read
- **GIVEN** an edge whose source is a list cell and whose filter predicate compares against cell `q`
- **WHEN** the dependency graph is built
- **THEN** the edge depends on both the list cell and `q`, and the topological order places `q` before the edge

#### Scenario: One pulse, no intermediate frame
- **GIVEN** a filtered list view and a single action that writes both the list cell and the predicate cell
- **WHEN** one pulse is evaluated
- **THEN** the view is rendered exactly once, from the post-write values of both cells, and no frame shows the list filtered by the stale predicate

#### Scenario: A predicate cycle refuses at gate 2
- **GIVEN** a predicate cell that is itself derived from the edge it constrains
- **WHEN** gate 2 runs
- **THEN** it refuses with a path-qualified message naming the cycle's participants in encounter order

### Requirement: Existing bytes, refusals and gates keep their meaning
This change SHALL be additive only. Every document that parsed before it SHALL
parse after it to a byte-identical `App`, every refusal category that existed
before SHALL keep its identifier and message shape, and the ≤5ms per-pulse bound
SHALL hold under a collection load. Cross-target parity (eval / JS / C++) SHALL
extend over the new bytes.

#### Scenario: Pre-change corpus is untouched
- **GIVEN** the byte-golden fixture set as it stood before this change
- **WHEN** the suite runs after this change
- **THEN** every fixture round-trips byte-identically, and the fixture file's removed-line count is zero

#### Scenario: Pulse bound holds under a collection load
- **GIVEN** a document holding a list of 1,000 keyed records with a filtered and sorted view
- **WHEN** one pulse is evaluated
- **THEN** p99 pulse time is ≤5ms, and the measured figure is printed by the gate

#### Scenario: Three targets agree byte for byte
- **GIVEN** a corpus document exercising every new constructor
- **WHEN** it is evaluated and projected on eval, JS and C++
- **THEN** the three serialized frames are byte-identical

### Requirement: The corpus gate prints representability as a number
Five reference documents SHALL live at `kernel/corpus/` — `todos.json`,
`board.json`, `feed.json`, `gallery.json`, `menu.json`. Each SHALL either parse,
fold from genesis, evaluate one pulse, project, and round-trip byte-identically,
or be refused with a path-qualified message naming the constructor the algebra
lacks. The gate SHALL print `corpus: N/5 representable` and SHALL enumerate the
missing constructor behind every refusal. A refusal is a passing outcome; a
crash, a silent truncation, or a parse that succeeds on a meaningless document
is a failure.

#### Scenario: todos is representable after this change
- **GIVEN** `kernel/corpus/todos.json` exercising a list of records, a repeater, add, drop, toggle, count and filter-by-cell
- **WHEN** the corpus gate runs
- **THEN** it parses, folds, evaluates, projects and round-trips byte-identically, and counts toward `N`

#### Scenario: gallery refuses by naming what is missing
- **GIVEN** `kernel/corpus/gallery.json`, a list of media records
- **WHEN** the corpus gate runs
- **THEN** it is refused with a path-qualified message naming the absent media constructor, the run does not crash, and the refusal is reported as a pass

#### Scenario: The gate states what it did not prove
- **WHEN** the corpus gate completes
- **THEN** it prints `corpus: N/5 representable` and, for each document short of a full application, names the later change it waits on (`layout`, `gesture`, `nav`, `media`, `flow`, `ffi`)
