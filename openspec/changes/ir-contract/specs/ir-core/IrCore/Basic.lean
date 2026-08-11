/- The Valoric IR core, formalized.

This module states the IR's value/type lattice, the node kinds, and the edit
events. It formalizes `kernel/ir/Ir.hx`; where the two disagree, the Haxe is
the bug until the proof is re-checked.

Notes on the encoding:
- Field names that collide with Lean keywords are renamed: `to` → `rhs`,
  `from` → `origin`, `at` → `screenAt`. The 9 node kinds, the 7 edit events,
  and the enum/structure names match the Haxe.
- Children are stored as `ChildEntry` (id, pos, role) and the tree is a
  `List (NodeId × NodeKind)` map; this keeps `NodeKind` a plain inductive so
  structures that hold it do not inherit universe metavariables from a mutual
  block.
- The only genuine cycle is `Pred → Expr → Fn → Pred`, which is one mutual
  block with `deriving instance` after it. -/

namespace IrCore

/-- Identity: a stable string id, not a position. `NodeId` and `CellId`
are distinct namespaces. -/
structure NodeId where name : String
deriving Repr, DecidableEq

structure CellId where name : String
deriving Repr, DecidableEq

inductive Dir | DH | DV
deriving Repr, DecidableEq

inductive Cols | C2 | C3 | C4 | C6
deriving Repr, DecidableEq

/-- The space ranks ARE the design tokens; the enum names the scale. -/
inductive SpaceRank | Micro | Inline | Within | GroupPad | Between | Sections | Page
deriving Repr, DecidableEq

inductive Ord | Up | Down
deriving Repr, DecidableEq

/-- Types. A record type carries named fields; a list type carries an element
type. Every value carries its own type, so a mismatched `Val` is
unrepresentable. -/
inductive Ty where
  | TInt | TStr | TBool
  | TList (of : Ty)
  | TRec (fields : List (String × Ty))
deriving Repr
-- Note: `Ty` recurses through `List`, which blocks auto-deriving
-- `DecidableEq` (the instance isn't available during derivation). The
-- convergence theorem is a `Prop` and never decides `Ty` equality, so
-- `Repr` alone is the spec's requirement.

inductive Step | PKey (k : String) | PField (name : String) | PRow
deriving Repr, DecidableEq

inductive Bin | BAdd | BSub | BMul | BDiv | BMod
deriving Repr, DecidableEq

inductive Slot | SText | SLabel
deriving Repr, DecidableEq

inductive Source | SCell (id : CellId) | SField (name : String)
deriving Repr, DecidableEq

/-- What a node means (kind) and what part it plays (role) are separate
axes. The role is what a target reads to answer a semantic element instead
of a bare div; `RNone` is the default. -/
inductive Role
  | RHead | RSub | RBody | RNote | RNav | RItem | RMedia | RVal | RNone
deriving Repr, DecidableEq

/-- A value carries its own type. The zero of a type is the runtime's seed,
never the document's stated value. -/
inductive Val where
  | VInt (i : Int)
  | VStr (s : String)
  | VBool (b : Bool)
  | VList (of : Ty) (items : List Val)
  | VRec (fields : List (String × Val))
deriving Repr
-- `Val` holds `Ty` and recurses through `List`; same derivation block as `Ty`.

structure Path where
  root : CellId
  steps : List Step
deriving Repr, DecidableEq

-- The three-way cycle `Pred → Expr → Fn → Pred`. (`mutual` blocks do not
-- accept doc-comments, so this is a plain comment.)
mutual
  inductive Expr where
    | XLit (v : Val)
    | XCell (c : CellId)
    | XField (name : String)
    | XBin (op : Bin) (l r : Expr)
    | XFn (f : Fn) (of : Expr)

  inductive Fn where
    | FIdStr | FUpper | FShowInt | FShowBool | FReadInt
    | FCount
    | FProject (field : String)
    | FSort (field : String) (dir : Ord)
    | FFilter (pred : Pred)

  structure Pred where
    field : String
    rhs : Expr
end
-- The mutual block (Expr, Fn, Pred) transitively contains `Val` (via
-- `Expr.XLit`), and `Val` cannot derive `DecidableEq` (it recurses
-- through `List`). `Repr` alone is the spec's requirement; the
-- convergence theorem is a `Prop` and never decides these equalities.
deriving instance Repr for Expr, Fn, Pred

/-- A field in an append payload: a name and the expression that computes
its value. Defined after the `mutual` block so its `origin : Expr` field
closes over a fully-resolved `Expr` (a forward reference would leave a
universe-level metavariable on the constructor). -/
structure AField where
  name : String
  origin : Expr
deriving Repr
-- `AField` holds `Expr` (mutual block); `DecidableEq` dropped — see the mutual block note.

/-- The seven edit events. Every mutation of the document is one of these;
there is no other way to change state. -/
inductive ActionData where
  | ASet (cell : CellId) (rhs : Val)
  | AToggle (path : Path)
  | AIncr (cell : CellId)
  | AAppend (list : CellId) (seq : CellId) (fields : List AField)
  | ADrop (list : CellId) (key : Expr)
  | APatch (path : Path) (rhs : Val)
  | AMove (fromCell : CellId) (toCell : CellId) (key : String) (before : Option String)
deriving Repr
-- `ActionData` holds `Expr` (mutual) and `Val`; `DecidableEq` dropped — see `Ty`.

/-- A child entry: stable identity, fractional position, and role. The
child's `NodeKind` is looked up in the document's `tree` by `id`, which is
what breaks the `NodeKind ↔ ChildEntry` recursion and keeps both types plain. -/
structure ChildEntry where
  id : NodeId
  pos : String
  role : Role := Role.RNone
deriving Repr, DecidableEq

/-- The nine node kinds. Children are `ChildEntry`s resolved by id. -/
inductive NodeKind where
  | NStack (dir : Dir) (gap : SpaceRank) (kids : List ChildEntry)
  | NText (content : String)
  | NButton (label : String) (act : ActionData)
  | NInput (cell : CellId) (placeholder : String)
  | NEach (src : CellId) (kids : List ChildEntry)
  | NImg (src : String) (alt : String)
  | NGrid (cols : Cols) (gap : SpaceRank) (kids : List ChildEntry)
  | NScreen (screenAt : CellId) (kids : List ChildEntry)
deriving Repr
-- `NodeKind` holds `ActionData`; `DecidableEq` dropped — see `Ty`.

structure Node where
  id : NodeId
  k : NodeKind
  role : Role := Role.RNone
deriving Repr
-- `Node` holds `NodeKind`; `DecidableEq` dropped — see `Ty`.

/-- A cell states exactly one origin: an init value, or a derivation
expression. Both seats are optional; the validity gate refuses both-together
and neither. -/
structure Cell where
  id : CellId
  ty : Ty
  init : Option Val := none
  origin : Option Expr := none
deriving Repr
-- `Cell` holds `Ty`/`Val`; `DecidableEq` dropped — see `Ty`.

structure EdgeData where
  src : Source
  fn : Fn
  dst : NodeId
  slot : Slot
deriving Repr
-- `EdgeData` holds `Fn` (mutual block); `DecidableEq` dropped — see the mutual block note.

/-- The document state. `v` is the schema version (exactly 0); the tree is a
`List (NodeId × NodeKind)`; `clock` is an optional TInt cell the caller
drives with every delta. -/
structure App where
  v : Int := 0
  cells : List Cell
  edges : List EdgeData
  tree : List (NodeId × NodeKind)
  clock : Option CellId := none
deriving Repr
-- `App` holds `List Cell` and `tree : List (NodeId × NodeKind)`; both
-- transitively contain `Ty`. `DecidableEq` dropped — see `Ty`.

/-- The gates. G1Shape validates structure (kinds, roles, positions); G2Graph
validates the dependency graph (types, well-formedness, no cycles). -/
inductive Gate | G1Shape | G2Graph
deriving Repr, DecidableEq

structure Refusal where
  gate : Gate
  path : String
  msg : String
deriving Repr, DecidableEq

/-- Parse folds into either a valid document or a named refusal. There is no
third outcome. -/
inductive Parsed where
  | PApp (app : App)
  | PRefusal (refusal : Refusal)
deriving Repr
-- `Parsed` holds `App`; `DecidableEq` dropped — see `Ty`.

end IrCore
