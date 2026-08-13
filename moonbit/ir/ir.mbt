// Valoric IR — the closed typed algebra (port of kernel/ir/Ir.hx).
// Everything the surface can say is one of these words; nothing else is
// representable. Invalid programs are unrepresentable, not handled.

// --- Identity newtypes (abstract scalars in the Haxe source) ---
pub struct NodeId(String)
pub struct CellId(String)

// --- Closed value-type enums ---
pub enum Dir {
  DH
  DV
}

pub enum Cols {
  C2
  C3
  C4
  C6
}

pub enum SpaceRank {
  Micro
  Inline
  Within
  GroupPad
  Between
  Sections
  Page
}

pub enum Ty {
  TInt
  TStr
  TBool
  TList(Ty)
  TRec(Array[Field])
} derive(Debug)

pub struct Field {
  name : String
  ty : Ty
} derive(Debug)

pub enum Step {
  PKey(String)
  PField(String)
  PRow
}

pub enum Ord {
  Up
  Down
}

pub enum Bin {
  BAdd
  BSub
  BMul
  BDiv
  BMod
}

pub struct Pred {
  field : String
  to : Expr
}

pub enum Fn {
  FIdStr
  FUpper
  FShowInt
  FShowBool
  FReadInt
  FCount
  FProject(String)
  FSort(String, Ord)
  FFilter(Pred)
}

pub enum Slot {
  SText
  SLabel
}

pub enum Val {
  VInt(Int)
  VStr(String)
  VBool(Bool)
  VList(Ty, Array[Val])
  VRec(Array[(String, Val)])
}

pub struct Path {
  root : CellId
  steps : Array[Step]
}

pub enum Source {
  SCell(CellId)
  SField(String)
}

pub struct AField {
  name : String
  from : Expr
}

pub enum Expr {
  XLit(Val)
  XCell(CellId)
  XField(String)
  XBin(Bin, Expr, Expr)
  XFn(Fn, Expr)
}

pub enum Role {
  RHead
  RSub
  RBody
  RNote
  RNav
  RItem
  RMedia
  RVal
  RNone
}

pub struct ChildEntry {
  id : NodeId
  pos : String
  k : NodeKind
  role : Role
  style : Array[(String, String)]
  x : Int?
  y : Int?
  w : Int?
  h : Int?
}

// Cross-package struct literal construction is disallowed in Moonbit, so the
// emitters (a different package) build Nodes through this constructor.
pub fn Node::make(id : NodeId, k : NodeKind, role : Role, style : Array[(String, String)]) -> Node {
  Node::{ id: id, k: k, role: role, style: style }
}

pub enum NodeKind {
  NStack(Dir, SpaceRank, Array[ChildEntry])
  NText(String)
  NButton(String, ActionData)
  NInput(CellId, String)
  NEach(CellId, Array[ChildEntry])
  NImg(String, String)
  NGrid(Cols, SpaceRank, Array[ChildEntry])
  NScreen(CellId, Array[ChildEntry])
  NCheckout(String, CellId)
}

pub enum ActionData {
  ASet(CellId, Val)
  AToggle(Path)
  AIncr(CellId)
  AAppend(CellId, CellId, Array[AField])
  ADrop(CellId, Expr)
  APatch(Path, Val)
  AMove(CellId, CellId, String, String?)
}

pub struct Cell {
  id : CellId
  ty : Ty
  init : Val?
  from_ : Expr?
}

pub struct EdgeData {
  src : Source
  func : Fn
  dst : NodeId
  slot : Slot
}

pub struct Node {
  id : NodeId
  k : NodeKind
  role : Role
  style : Array[(String, String)]
}

pub struct App {
  v : Int
  cells : Array[Cell]
  edges : Array[EdgeData]
  root : Node
  clock : CellId?
}

// --- A faithful demo app: a counter with one button that adds one ---
pub fn demo_app() -> App {
  let counter : CellId = CellId("counter")
  let cells : Array[Cell] = [
    Cell::{ id: counter, ty: TInt, init: Some(VInt(0)), from_: None },
  ]
  let root : Node = Node::{
    id: NodeId("root"),
    k: NStack(DH, Within, [
      ChildEntry::{
        id: NodeId("title"), pos: "0.0", k: NText("Counter"), role: RHead,
        style: [], x: None, y: None, w: None, h: None,
      },
      ChildEntry::{
        id: NodeId("count"), pos: "0.5", k: NText("0"), role: RVal,
        style: [], x: None, y: None, w: None, h: None,
      },
      ChildEntry::{
        id: NodeId("inc"), pos: "1.0", k: NButton("Add one", AIncr(counter)),
        role: RNone, style: [], x: None, y: None, w: None, h: None,
      },
    ]),
    role: RNone,
    style: [],
  }
  App::{ v: 0, cells: cells, edges: [], root: root, clock: None }
}
