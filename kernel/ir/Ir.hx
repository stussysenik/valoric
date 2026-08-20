package kernel.ir;

import kernel.canonical.*;
import kernel.scale.Scale.Style;

// [a-z][a-z0-9-]{0,63}; unique per tree
abstract NodeId(String) from String to String {}

// same charset; separate namespace; unique per app
abstract CellId(String) from String to String {}

enum Dir { DH; DV; }

// Closed column count: the grid's only integer comes from the enum, never
// from the document.
enum Cols { C2; C3; C4; C6; }

// names ARE the ds tokens.json space ranks
enum SpaceRank { Micro; Inline; Within; GroupPad; Between; Sections; Page; }

@:structInit class Field {
  public var name: String;
  public var ty: Ty;
}

enum Ty { TInt; TStr; TBool; TList(of: Ty); TRec(fields: Array<Field>); }

// One place in a value, addressed by identity: an item by its key, a field by
// its name. There is no positional step — a position is not an identity, so an
// address cannot survive a reorder if it is allowed to name one.
// PRow is identity, not position: it names the item the press came from, and
// is bound to that item's key before resolution. Unbound it resolves to none.
enum Step { PKey(k: String); PField(name: String); PRow; }

// Sort direction is its own word: Dir is the axis a stack runs along, and one
// word means one concept.
enum Ord { Up; Down; }

// An expression is closed and recursive: a literal written into the document, a
// cell read at evaluation time, a field of the enclosing repeater's item, an
// operator over two expressions, or a λ applied to one. Nothing else can be
// compared against or built from. A field is legal only where such an item
// exists — pressed outside a repeater, it refuses.
enum Expr {
  XLit(v: Val);
  XCell(c: CellId);
  XField(name: String);
  XBin(op: Bin, l: Expr, r: Expr);
  XFn(f: Fn, of: Expr);
}

// The closed operator set. Every operator is int,int→int; BAdd alone is also
// str,str→str. The list order is Ir.bins, and the wire spellings round-trip
// through binName/readBin.
enum Bin { BAdd; BSub; BMul; BDiv; BMod; }

// field == to. One comparator: a filter tests identity of a field against an
// expression, and the field's type decides what equality means.
@:structInit class Pred {
  public var field: String;
  public var to: Expr;
}

// The collection λs carry a payload, so they have no single-word wire form yet:
// readFn refuses them and no parsed document can hold one. They are reachable
// from a built App, which is what the typing rules are stated over.
enum Fn {
  FIdStr; FUpper; FShowInt; FShowBool; FReadInt;
  FCount;
  FProject(field: String);
  FSort(field: String, dir: Ord);
  FFilter(pred: Pred);
}

enum Slot { SText; SLabel; }

// payload carries its own type: a mismatched Val is unrepresentable
enum Val { VInt(i: Int); VStr(s: String); VBool(b: Bool); VList(of: Ty, items: Array<Val>); VRec(fields: Map<String, Val>); }

@:structInit class Path {
  public var root: CellId;
  public var steps: Array<Step>;
}

enum Source { SCell(id: CellId); SField(name: String); }

// One built field of an appended record: its name, and where its value comes
// from at press time.
@:structInit class AField {
  public var name: String;
  public var from: Expr;
}

// A payload is a literal only where nothing else could be meant. Append builds
// its record from operands, drop names its row by one, and toggle flips a bool
// at a path — so "add what was typed" and "drop this row" are sayable.
enum ActionData {
  ASet(cell: CellId, to: Val);
  AToggle(path: Path);
  AIncr(cell: CellId);
  AAppend(list: CellId, seq: CellId, fields: Array<AField>);
  ADrop(list: CellId, key: Expr);
  APatch(path: Path, to: Val);
  AMove(from: CellId, to: CellId, key: String, before: Null<String>);
}

// What a node is, as one parameter over a closed nine-word domain. The kind
// says how a node behaves; the role says what part it plays, which is what a
// target reads to answer a semantic element instead of a bare div. RNone is the
// default and Ser omits it, so every document written before this field
// existed carries the bytes it carried then. The R prefix is not decoration:
// bare None collides with haxe.ds.Option in Style's seats and bare Val with the
// Val enum.
enum Role {
  RHead; RSub; RBody; RNote; RNav; RItem; RMedia; RVal; RNone;
}

// A child with a stable identity, a fractional position for ordering, and a
// node kind. The pos field is a base-64 fraction between neighbors — only the
// moved child's pos changes on reorder (single Set patch in the ledger).
// role lives here as well as on Node: a stack's kids are ChildEntry, so a role
// on Node alone could not reach a list item.
// x/y are optional absolute coordinates (scene units, lattice-quantised). When
// both are set the child is placed at parentOrigin + (x,y) and removed from the
// flex flow (Figma absolute-placement semantics); when either is null the child
// lays out by pos as before. Optional and default-null, so no existing document
// is affected and the closed algebra is unchanged.
@:structInit class ChildEntry {
  public var id: NodeId;
  public var pos: String;
  public var k: NodeKind;
  public var style: Style = {};
  public var role: Role = RNone;
  public var x: Null<Int> = null;
  public var y: Null<Int> = null;
  // Optional absolute size (scene units, lattice-quantised). When both are set
  // the child's box is forced to w×h regardless of what its kind computes — an
  // empty stack a rect/ellipse/frame is minted into is 0×0 until a drag gives it
  // this size, so without it a created shape is invisible and not hittable. The
  // layout predicate honors the pair for every container kind, mirroring x/y.
  public var w: Null<Int> = null;
  public var h: Null<Int> = null;
}

enum NodeKind {
  NStack(dir: Dir, gap: SpaceRank, kids: Array<ChildEntry>);
  NText(content: String);
  NButton(label: String, act: ActionData);
  NInput(cell: CellId, placeholder: String);
  NEach(src: CellId, kids: Array<ChildEntry>);
  NImg(src: String, alt: String);
  NGrid(cols: Cols, gap: SpaceRank, kids: Array<ChildEntry>);
  // Router. kids are the screens in fractional order; a screen's route name is
  // its ChildEntry.id. at names a TStr cell holding the id of the screen shown.
  NScreen(at: CellId, kids: Array<ChildEntry>);
  // Checkout button. label is the button text; list is the cart cell whose
  // contents are POSTed to the merchant's payment endpoint. An external
  // side-effect, so it is a node (per-target rendering) not an action.
  NCheckout(label: String, list: CellId);
}

// A cell states exactly one origin: an init value written into the document, or
// an expression it is derived from. Both seats are nullable and gate 1 refuses
// both together and neither at all, so a cell that states init carries the bytes
// it carried before `from` existed. A derived cell holds no init: the zero its
// type names is the runtime's to seed, not the document's to state, and a
// placeholder here would be dropped by Ser without a word — the round trip
// refuses a cell carrying two origins instead of quietly keeping one.
@:structInit class Cell {
  public var id: CellId;
  public var ty: Ty;
  public var init: Null<Val> = null;
  public var from: Null<Expr> = null;
}

@:structInit class EdgeData {
  public var src: Source;
  public var fn: Fn;
  public var dst: NodeId;
  public var slot: Slot;
  // Motion over time: how the property moves between keyframes. Absent by
  // default, so a document without animation carries the bytes it carried
  // before the field existed. Valid only on clock-sourced edges — animation is
  // a function of the document's time, so gate 2 refuses an `anim` here on any
  // other source.
  public var anim: Null<Anim> = null;
}

@:structInit class Node {
  public var id: NodeId;
  public var k: NodeKind;
  public var style: Style = {};
  public var role: Role = RNone;
}

@:structInit class App {
  public var v: Int; // schema version; exactly 0
  public var cells: Array<Cell>;
  public var edges: Array<EdgeData>;
  public var root: Node;
  // Time is a value the document names, never a service the runtime owns: one
  // TInt cell holds elapsed milliseconds and the caller supplies every delta.
  // Absent by default, so a document without motion carries the bytes it
  // carried before the field existed.
  public var clock: Null<CellId> = null;
  // Provenance: the creation this one was forked from and the version folded to
  // make this genesis. Inert to the evaluator — it names the document's origin,
  // never its behavior — but it is part of the document, so it round-trips
  // through parse/serialize, travels with clone/pull, and makes every fork's
  // genesis hash distinct from its parent's (a parent never carries this key).
  // Absent by default, so an original creation carries the bytes it carried
  // before the field existed.
  public var fork: Null<JsonValue> = null;
}

enum Gate { G1Shape; G2Graph; }

@:structInit class Refusal {
  public var gate: Gate;
  public var path: String;
  public var msg: String;
  public function render(): String { return '$path: $msg'; }
}

enum Parsed { PApp(app: App); PRefusal(refusal: Refusal); }

// A λ typed against one input: an output type, or the reason it cannot apply.
enum Checked { COk(t: Ty); CRefusal(msg: String); }

typedef Proposer = String->Refusal->String;

enum Repaired { RApp(app: App, attempts: Int); RTrail(trail: Array<Refusal>); }

// The repair loop's carried state. A step returns a new one; nothing here is
// mutated, so the same state can be driven twice and yield the same trail.
@:structInit class Mend {
  public var cur: String;
  public var trail: Array<Refusal>;
  public var tries: Int;
}

// What the loop needs next, as data. TAsk names the bytes and the refusal a
// proposer must answer, plus the state to hand back — so the attempt bound
// and the identical-bytes stop live in the policy, never in a driver.
enum Turn { TDone(r: Repaired); TAsk(bytes: String, why: Refusal, at: Mend); }

// A proposal, or the refusal the proposer itself earned. `Proposer` returns
// bytes and cannot carry a fault; this can, which is what lets a provider's
// own failure reach the trail instead of a thrown exception.
enum Answer { ABytes(bytes: String); ANo(why: Refusal); }

// A proposer that answers later: the same two inputs, one continuation. The
// target the face runs on has no blocking HTTP, so a network provider drives
// the loop through this rather than through `Proposer`.
typedef Asker = String->Refusal->(Answer->Void)->Void;

class Ir {
  // A collection λ's output type is a function of its input type, so a fixed
  // signature cannot state it. check answers for every Fn against every Ty and
  // never throws. A refusal names the shape wanted; the gate that calls it
  // appends the source cell and the type found there.
  public static function check(f: Fn, inn: Ty): Checked {
    return switch f {
      case FIdStr | FUpper: eqTy(inn, TStr) ? COk(TStr) : wants(f, TStr);
      case FShowInt: eqTy(inn, TInt) ? COk(TStr) : wants(f, TInt);
      case FShowBool: eqTy(inn, TBool) ? COk(TStr) : wants(f, TBool);
      // The inverse of show-int, and the only way a str an input wrote enters
      // arithmetic.
      case FReadInt: eqTy(inn, TStr) ? COk(TInt) : wants(f, TStr);
      case FCount: switch inn {
        case TList(_): COk(TInt);
        case TInt | TStr | TBool | TRec(_): CRefusal("count wants a list source");
      }
      case FProject(field): switch elemFields(inn) {
        case null: CRefusal("project wants a list of records source");
        case fs: switch fieldTy(fs, field) {
          case null: CRefusal('project "$field" is absent, the record carries ${fieldNames(fs)}');
          case t: COk(TList(t));
        }
      }
      case FSort(field, _): switch elemFields(inn) {
        case null: CRefusal("sort wants a list of records source");
        case fs: switch fieldTy(fs, field) {
          case null: CRefusal('sort "$field" is absent, the record carries ${fieldNames(fs)}');
          case t: scalar(t) ? COk(inn) : CRefusal('sort "$field" is ${tyName(t)}, sort wants a scalar field');
        }
      }
      case FFilter(pred): switch elemFields(inn) {
        case null: CRefusal("filter wants a list of records source");
        case fs: switch fieldTy(fs, pred.field) {
          case null: CRefusal('filter "${pred.field}" is absent, the record carries ${fieldNames(fs)}');
          case t: switch pred.to {
            // Every shape but a literal is typed by gate 2, which alone holds
            // the cell table and knows the enclosing repeater — an operator or
            // a λ can read either, so neither is typeable here.
            case XCell(_) | XField(_) | XBin(_, _, _) | XFn(_, _): COk(inn);
            case XLit(v): eqTy(tyOf(v), t)
              ? COk(inn)
              : CRefusal('filter "${pred.field}" is ${tyName(t)}, the literal holds ${tyName(tyOf(v))}');
          }
        }
      }
    }
  }

  static function wants(f: Fn, t: Ty): Checked {
    return CRefusal('${fnName(f)} wants ${aTy(t)} source');
  }

  // What a λ computes, stated once. Eval.lam is this projected to str, so a λ
  // cannot mean one thing on an edge and another inside an expression. Total
  // over every wire-form λ, count included: count is named by fns and readFn
  // and typed by check, so a derived cell can hold one and apply must compute
  // it. sort has no wire word but a built document reaches it the same way —
  // check types it, no edge can carry a list into a str slot, and a derived
  // list cell walks it through here. project reaches apply the same way and is
  // computed here. filter alone is answered by eval one layer out, so no
  // well-typed document ever reaches its branch.
  public static function apply(f: Fn, v: Val): Val {
    return switch [f, v] {
      case [FIdStr, VStr(s)]: VStr(s);
      case [FUpper, VStr(s)]: VStr(s.toUpperCase());
      case [FShowInt, VInt(i)]: VStr(Std.string(i));
      case [FShowBool, VBool(b)]: VStr(b ? "true" : "false");
      case [FReadInt, VStr(s)]: VInt(readInt(s));
      // A count is the item tally and nothing else: an empty list counts zero,
      // and the element type never enters. check refuses every non-list source,
      // so the scalar cases fall to the ill-typed line below.
      case [FCount, VList(_, items)]: VInt(items.length);
      // A sort answers its source reordered, never a new element type: check
      // returns the source list type, so a derived list cell can hold one and
      // apply must compute it. The order is sortItems' total comparator, so it
      // is a function of the data and not of the target's Array.sort.
      case [FSort(field, dir), VList(el, items)]: VList(el, sortItems(items, field, dir));
      // A projection answers a list of the field's type, one output per input,
      // source order kept: check returns TList(fieldTy), so a derived list cell
      // can hold one and apply must compute it. No ordering rule enters. The
      // element type is read from the source's element record rather than from
      // the items, so an empty list still carries the type check promised. A
      // record that omits the field answers that type's zero — the projection
      // stays total, which is what keeps every intermediate state valid.
      case [FProject(field), VList(TRec(fs), items)] if (fieldTy(fs, field) != null):
        var t = fieldTy(fs, field);
        VList(t, [for (it in items) {
          var got = fieldOf(it, field);
          got == null ? zero(t) : got;
        }]);
      case [FIdStr | FUpper | FShowInt | FShowBool | FReadInt | FCount | FSort(_, _) | FProject(_), _]:
        throw 'gate 2 admitted an ill-typed edge: ${fnName(f)} on ${tyName(tyOf(v))}';
      case [FFilter(_), _]:
        throw 'gate 2 admitted ${fnName(f)} into a slot';
    }
  }

  // Written by hand: Std.parseInt's accepted forms differ across targets (0x
  // prefixes, leading whitespace), and a boundary that reads differently on cpp
  // and js is a byte-parity defect. Accepted: one optional leading "-" then one
  // or more ASCII digits and nothing else. Every other str is 0.
  public static function readInt(s: String): Int {
    var neg = s.charAt(0) == "-";
    var i = neg ? 1 : 0;
    if (i >= s.length) return 0;
    var n = 0.0;
    while (i < s.length) {
      var c = s.charCodeAt(i);
      if (c < 48 || c > 57) return 0;
      // Capped past the int range so the mantissa stays exact on both targets;
      // clamp saturates from here.
      if (n < 4294967296.0) n = n * 10 + (c - 48);
      i++;
    }
    return clamp(neg ? -n : n);
  }

  public static final INT_MAX = 2147483647;
  public static final INT_MIN = -2147483647 - 1;

  // Haxe Int wraps on cpp and promotes to a double on js, so every arithmetic
  // result is computed in Float and clamped here: a 31x31-bit product is exact
  // in a 53-bit mantissa on both targets, which makes the clamp the same
  // arithmetic everywhere.
  public static function clamp(n: Float): Int {
    if (n >= INT_MAX) return INT_MAX;
    if (n <= INT_MIN) return INT_MIN;
    return Std.int(n);
  }

  // An expression is read against the caller's world: the two lookups belong to
  // whoever holds the cell table and knows the enclosing row, so the derived
  // pass and the press path share one evaluator and a cell cannot compute one
  // value in a slot and another in an action.
  // Every cell an expression reads, in encounter order. Stated once because a
  // dependency set that disagrees with eval is a stale frame: a filter's
  // predicate reads cells too, so it belongs to the set that decides both the
  // topological order and the cycle refusal.
  public static function exprCells(x: Expr): Array<String> {
    return switch x {
      case XLit(_) | XField(_): [];
      case XCell(c): [c];
      case XBin(_, l, r): exprCells(l).concat(exprCells(r));
      case XFn(FFilter(p), of): exprCells(of).concat(exprCells(p.to));
      case XFn(_, of): exprCells(of);
    }
  }

  public static function eval(x: Expr, cell: CellId -> Val, field: String -> Val): Val {
    return switch x {
      case XLit(v): v;
      case XCell(c): cell(c);
      case XField(name): field(name);
      case XBin(op, l, r): bin(op, eval(l, cell, field), eval(r, cell, field));
      // A filter is the one λ whose payload is itself an expression, so it is
      // evaluated in the same environment as its source rather than through
      // apply, which sees only a value.
      case XFn(FFilter(p), src): switch eval(src, cell, field) {
        case VList(el, items): VList(el, keepItems(items, p.field, eval(p.to, cell, field)));
        case v: throw 'gate 2 admitted filter on ${tyName(tyOf(v))}';
      }
      case XFn(f, of): apply(f, eval(of, cell, field));
    }
  }

  // Total over every int pair: / truncates toward zero (Std.int, inside clamp),
  // % takes the sign of its left operand, and a zero right operand answers 0 in
  // both rather than reaching a target's trap. + alone also concatenates, left
  // then right. Every other pairing is refused by gate 2, so it is unreachable.
  static function bin(op: Bin, l: Val, r: Val): Val {
    return switch [op, l, r] {
      case [BAdd, VStr(a), VStr(b)]: VStr(a + b);
      case [BAdd, VInt(a), VInt(b)]: VInt(clamp(wide(a) + b));
      case [BSub, VInt(a), VInt(b)]: VInt(clamp(wide(a) - b));
      case [BMul, VInt(a), VInt(b)]: VInt(clamp(wide(a) * b));
      case [BDiv, VInt(a), VInt(b)]: VInt(b == 0 ? 0 : clamp(wide(a) / b));
      case [BMod, VInt(a), VInt(b)]: VInt(b == 0 ? 0 : clamp(rem(wide(a), wide(b))));
      case [BAdd | BSub | BMul | BDiv | BMod, _, _]:
        throw 'gate 2 admitted ${binName(op)} on ${tyName(tyOf(l))} and ${tyName(tyOf(r))}';
    }
  }

  // The widening every arithmetic case goes through, and it must be an
  // arithmetic one: neither a `(i : Float)` type check nor a declared Float
  // return converts the value on the eval target, which keeps the Int
  // representation and then wraps the very sum clamp was meant to saturate.
  // Multiplying by 1.0 is the operation that promotes on every target.
  static inline function wide(i: Int): Float {
    return i * 1.0;
  }

  // The remainder of a division truncated toward zero, so the sign follows the
  // left operand instead of the host language's % operator. Float end to end:
  // INT_MIN / -1 overflows an Int quotient on the way to the remainder.
  static function rem(a: Float, b: Float): Float {
    var q = a / b;
    return a - b * (q < 0 ? Math.fceil(q) : Math.ffloor(q));
  }

  public static function aTy(t: Ty): String {
    return switch t {
      case TInt: "an int";
      case TStr: "a str";
      case TBool: "a bool";
      case TList(_): "a list";
      case TRec(_): "a record";
    }
  }

  static function scalar(t: Ty): Bool {
    return switch t {
      case TInt | TStr | TBool: true;
      case TList(_) | TRec(_): false;
    }
  }

  // The element record of a list, or none for anything else.
  public static function elemFields(t: Ty): Null<Array<Field>> {
    return switch t {
      case TList(TRec(fs)): fs;
      case TInt | TStr | TBool | TRec(_) | TList(_): null;
    }
  }

  public static function fieldTy(fs: Array<Field>, name: String): Null<Ty> {
    for (f in fs) if (f.name == name) return f.ty;
    return null;
  }

  public static function fieldNames(fs: Array<Field>): String {
    return [for (f in sortFields(fs)) '"${f.name}"'].join(", ");
  }

  // Order is preserved: a filter removes items and never reorders the rest.
  // The comparison is eqVal, so the field's own type decides what equality
  // means, and an absent field matches nothing.
  public static function keepItems(items: Array<Val>, field: String, to: Val): Array<Val> {
    var out = [];
    for (it in items) {
      var got = fieldOf(it, field);
      if (got != null && eqVal(got, to)) out.push(it);
    }
    return out;
  }

  // Stable by construction rather than by the runtime: cmpVal is a total order
  // and the authored index breaks every one of its ties, so no two seats ever
  // compare 0 and the permutation is the same whichever algorithm Array.sort
  // happens to be on the target. Order is data.
  public static function sortItems(items: Array<Val>, field: String, dir: Ord): Array<Val> {
    var seats = [for (i in 0...items.length) {i: i, v: items[i]}];
    seats.sort((a, b) -> {
      var c = cmpVal(fieldOf(a.v, field), fieldOf(b.v, field));
      if (c == 0) return a.i - b.i;
      return dir == Up ? c : -c;
    });
    return [for (s in seats) s.v];
  }

  static function fieldOf(v: Val, name: String): Null<Val> {
    return switch v {
      case VRec(fs): fs.get(name);
      case VInt(_) | VStr(_) | VBool(_) | VList(_, _): null;
    }
  }

  // A total order over the value space, which is what makes a sort's result a
  // function of the data: Array.sort's algorithm and its stability both differ
  // by target, so only a comparator that never contradicts itself yields the
  // same permutation on cpp and js. The constructor rank orders values whose
  // shapes differ — answering 0 across shapes would be intransitive (an int
  // below another int, both "equal" to a str between them) and two targets
  // would then disagree on a mixed field. Composites share one class: gate 2
  // admits only a scalar sort field, so they are indistinguishable here and
  // fall to the authored index, which is an equivalence class and stays
  // consistent. An absent field ranks first, before every present value.
  static function cmpVal(a: Null<Val>, b: Null<Val>): Int {
    var ra = valRank(a);
    var rb = valRank(b);
    if (ra != rb) return ra < rb ? -1 : 1;
    return switch [a, b] {
      case [VInt(x), VInt(y)]: x < y ? -1 : (x > y ? 1 : 0);
      case [VStr(x), VStr(y)]: Canonical.compareUtf8(x, y);
      case [VBool(x), VBool(y)]: x == y ? 0 : (x ? 1 : -1);
      case [_, _]: 0;
    }
  }

  static function valRank(v: Null<Val>): Int {
    if (v == null) return 0;
    return switch v {
      case VBool(_): 1;
      case VInt(_): 2;
      case VStr(_): 3;
      case VList(_, _): 4;
      case VRec(_): 5;
    }
  }

  public static function slotTy(s: Slot): Ty {
    return switch s {
      case SText: TStr;
      case SLabel: TStr;
    }
  }

  // Structural equality. Type.enumEq compares TRec's Array<Field> by reference,
  // so two records with the same fields are not equal under it. Field order is
  // not meaning: both sides are sorted before comparison. Recursion terminates
  // at MAX_DEPTH, which gate 1 has already enforced.
  public static function eqTy(a: Ty, b: Ty): Bool {
    return switch [a, b] {
      case [TInt, TInt] | [TStr, TStr] | [TBool, TBool]: true;
      case [TList(x), TList(y)]: eqTy(x, y);
      case [TRec(fx), TRec(fy)]:
        if (fx.length != fy.length) false
        else {
          var sx = sortFields(fx);
          var sy = sortFields(fy);
          var same = true;
          for (i in 0...sx.length) {
            if (sx[i].name != sy[i].name || !eqTy(sx[i].ty, sy[i].ty)) same = false;
          }
          same;
        }
      case [_, _]: false;
    }
  }

  // Structural equality over values, the counterpart of eqTy. Type.enumEq
  // compares VList's items array and VRec's field map by reference, so two
  // separately built but identical composites are unequal under it — a wrong
  // answer that only shows once a Val is composite. Depth is bounded by
  // MAX_DEPTH, the same bound gate 1 enforces on the type a value conforms to.
  public static function eqVal(a: Null<Val>, b: Null<Val>): Bool {
    if (a == null || b == null) return a == b;
    return eqAt(a, b, 0);
  }

  // d counts the composite constructors already entered above this value.
  static function eqAt(a: Val, b: Val, d: Int): Bool {
    return switch [a, b] {
      case [VInt(x), VInt(y)]: x == y;
      case [VStr(x), VStr(y)]: x == y;
      case [VBool(x), VBool(y)]: x == y;
      case [VList(tx, ix), VList(ty, iy)]:
        bound(d);
        if (!eqTy(tx, ty) || ix.length != iy.length) false
        else {
          var same = true;
          for (i in 0...ix.length) if (!eqAt(ix[i], iy[i], d + 1)) same = false;
          same;
        }
      case [VRec(fx), VRec(fy)]:
        bound(d);
        var same = true;
        var seen = 0;
        for (k in fx.keys()) {
          seen++;
          var other = fy.get(k);
          if (other == null || !eqAt(fx.get(k), other, d + 1)) same = false;
        }
        var held = 0;
        for (_ in fy.keys()) held++;
        same && seen == held;
      case [_, _]: false;
    }
  }

  static function bound(d: Int): Void {
    if (d + 1 > MAX_DEPTH) throw 'a value nests past MAX_DEPTH=$MAX_DEPTH';
  }

  public static function sortFields(fs: Array<Field>): Array<Field> {
    var out = fs.copy();
    out.sort((a, b) -> a.name < b.name ? -1 : (a.name > b.name ? 1 : 0));
    return out;
  }

  public static function tyOf(v: Val): Ty {
    return switch v {
      case VInt(_): TInt;
      case VStr(_): TStr;
      case VBool(_): TBool;
      case VList(of, _): TList(of);
      case VRec(fields): {
        var fs: Array<Field> = [];
        for (name in fields.keys()) fs.push({name: name, ty: tyOf(fields.get(name))});
        fs.sort((a, b) -> a.name < b.name ? -1 : (a.name > b.name ? 1 : 0));
        TRec(fs);
      }
    }
  }

  // sText -> nText, sLabel -> nButton
  public static function ownsSlot(k: NodeKind, s: Slot): Bool {
    return switch [k, s] {
      case [NText(_), SText]: true;
      case [NButton(_, _), SLabel]: true;
      case [NText(_), SLabel]: false;
      case [NButton(_, _), SText]: false;
      case [NStack(_, _, _), _]: false;
      case [NInput(_, _), _]: false;
      case [NEach(_, _), _]: false;
      case [NImg(_, _), _]: false;
      case [NGrid(_, _, _), _]: false;
      case [NScreen(_, _), _]: false;
      case [NCheckout(_, _), _]: false;
    }
  }

  public static function kindName(k: NodeKind): String {
    return switch k {
      case NStack(_, _, _): "stack";
      case NText(_): "text";
      case NButton(_, _): "button";
      case NInput(_, _): "input";
      case NEach(_, _): "each";
      case NImg(_, _): "img";
      case NGrid(_, _, _): "grid";
      case NScreen(_, _): "screen";
      case NCheckout(_, _): "checkout";
    }
  }

  // The first string a document says, in document order — what a rendering
  // names the creation by when the IR carries no title field. A pure document
  // read, so it belongs beside the other reads here rather than in a walk that
  // needs a runtime: a repeater's rows and a router's shown screen are already
  // decided by the time a document is read this way (Eval.fold).
  public static function firstText(k: NodeKind): Null<String> {
    return switch k {
      case NText(c): c == "" ? null : c;
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids): {
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        for (kid in sorted) {
          var t = firstText(kid.k);
          if (t != null && t != "") return t;
        }
        null;
      }
      case NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): null;
    }
  }

  public static function colsName(c: Cols): String {
    return switch c {
      case C2: "2";
      case C3: "3";
      case C4: "4";
      case C6: "6";
    }
  }

  public static function colsCount(c: Cols): Int {
    return switch c {
      case C2: 2;
      case C3: 3;
      case C4: 4;
      case C6: 6;
    }
  }

  public static function readCols(s: String): Null<Cols> {
    return switch s {
      case "2": C2;
      case "3": C3;
      case "4": C4;
      case "6": C6;
      case _: null;
    }
  }

  public static function dirName(d: Dir): String {
    return switch d {
      case DH: "h";
      case DV: "v";
    }
  }

  public static function rankName(r: SpaceRank): String {
    return switch r {
      case Micro: "micro";
      case Inline: "inline";
      case Within: "within-group";
      case GroupPad: "group-pad";
      case Between: "between-groups";
      case Sections: "between-sections";
      case Page: "page";
    }
  }

  public static function tyName(t: Ty): String {
    return switch t {
      case TInt: "int";
      case TStr: "str";
      case TBool: "bool";
      case TList(_): "list";
      case TRec(_): "rec";
    }
  }

  // The wire name of a value's constructor, for refusal text.
  public static function valName(v: Val): String {
    return switch v {
      case VInt(_): "int";
      case VStr(_): "str";
      case VBool(_): "bool";
      case VList(_, _): "list";
      case VRec(_): "rec";
    }
  }

  // Resolution is a lookup, not a search: a step that names nothing yields
  // none and stops. No step names a position, so no position is ever
  // substituted for an absent key — an address means the same item or nothing.
  public static function resolve(v: Val, steps: Array<Step>): Null<Val> {
    var cur: Null<Val> = v;
    for (s in steps) {
      if (cur == null) return null;
      cur = step(cur, s);
    }
    return cur;
  }

  static function step(v: Val, s: Step): Null<Val> {
    return switch [v, s] {
      case [VList(_, items), PKey(k)]: {
        var hit: Null<Val> = null;
        for (it in items) {
          switch it {
            case VRec(f): switch f.get("key") {
              case VStr(kk): if (kk == k && hit == null) hit = it;
              case _:
            }
            case _:
          }
        }
        hit;
      }
      case [VRec(fields), PField(name)]: fields.get(name);
      case [_, _]: null;
    }
  }

  // Rebuilds a value with one place replaced, sharing nothing it changed and
  // copying nothing it did not. None when the path does not resolve, so a
  // caller can refuse instead of writing a hole.
  public static function patchIn(v: Val, steps: Array<Step>, to: Val): Null<Val> {
    if (steps.length == 0) return to;
    var rest = steps.slice(1);
    return switch [v, steps[0]] {
      case [VList(of, items), PKey(k)]: {
        var out: Array<Val> = [];
        var hit = false;
        for (it in items) {
          var mine = !hit && switch it {
            case VRec(f): switch f.get("key") { case VStr(kk): kk == k; case _: false; }
            case _: false;
          };
          if (mine) {
            var sub = patchIn(it, rest, to);
            if (sub == null) return null;
            hit = true;
            out.push(sub);
          } else out.push(it);
        }
        hit ? VList(of, out) : null;
      }
      case [VRec(fields), PField(name)]: {
        if (!fields.exists(name)) return null;
        var sub = patchIn(fields.get(name), rest, to);
        if (sub == null) return null;
        var m = new Map<String, Val>();
        for (k in fields.keys()) m.set(k, fields.get(k));
        m.set(name, sub);
        VRec(m);
      }
      case [_, _]: null;
    }
  }

  // The value a type starts at, so a consumed source returns to its origin.
  public static function zero(t: Ty): Val {
    return switch t {
      case TInt: VInt(0);
      case TStr: VStr("");
      case TBool: VBool(false);
      case TList(of): VList(of, []);
      case TRec(fs): {
        var m = new Map<String, Val>();
        for (f in fs) m.set(f.name, zero(f.ty));
        VRec(m);
      }
    }
  }

  // A path is resolved against a pressed row by naming that row's key; an
  // unbound PRow reaches step() and resolves to none.
  public static function bindRow(p: Path, row: Null<String>): Path {
    if (row == null) return p;
    return {root: p.root, steps: [for (s in p.steps) switch s { case PRow: PKey(row); case _: s; }]};
  }

  public static function stepName(s: Step): String {
    return switch s {
      case PKey(k): 'key "$k"';
      case PField(name): 'field "$name"';
      case PRow: "this row";
    }
  }

  public static function fnName(f: Fn): String {
    return switch f {
      case FIdStr: "id-str";
      case FUpper: "upper";
      case FShowInt: "show-int";
      case FShowBool: "show-bool";
      case FReadInt: "read-int";
      case FCount: "count";
      case FProject(_): "project";
      case FSort(_, _): "sort";
      case FFilter(_): "filter";
    }
  }

  public static function slotName(s: Slot): String {
    return switch s {
      case SText: "text";
      case SLabel: "label";
    }
  }

  public static function actName(a: ActionData): String {
    return switch a {
      case ASet(_, _): "set";
      case AToggle(_): "toggle";
      case AIncr(_): "incr";
      case AAppend(_, _, _): "append";
      case ADrop(_, _): "drop";
      case APatch(_, _): "patch";
      case AMove(_, _, _, _): "move";
    }
  }

  public static function readDir(s: String): Null<Dir> {
    return switch s {
      case "h": DH;
      case "v": DV;
      default: null;
    }
  }

  public static function readRank(s: String): Null<SpaceRank> {
    return switch s {
      case "micro": Micro;
      case "inline": Inline;
      case "within-group": Within;
      case "group-pad": GroupPad;
      case "between-groups": Between;
      case "between-sections": Sections;
      case "page": Page;
      default: null;
    }
  }

  public static function readTy(s: String): Null<Ty> {
    return switch s {
      case "int": TInt;
      case "str": TStr;
      case "bool": TBool;
      default: null;
    }
  }

  public static function readFn(s: String): Null<Fn> {
    return switch s {
      case "id-str": FIdStr;
      case "upper": FUpper;
      case "show-int": FShowInt;
      case "show-bool": FShowBool;
      case "read-int": FReadInt;
      case "count": FCount;
      default: null;
    }
  }

  public static function binName(b: Bin): String {
    return switch b {
      case BAdd: "+";
      case BSub: "-";
      case BMul: "*";
      case BDiv: "/";
      case BMod: "%";
    }
  }

  public static function readBin(s: String): Null<Bin> {
    return switch s {
      case "+": BAdd;
      case "-": BSub;
      case "*": BMul;
      case "/": BDiv;
      case "%": BMod;
      default: null;
    }
  }

  public static function readSlot(s: String): Null<Slot> {
    return switch s {
      case "text": SText;
      case "label": SLabel;
      default: null;
    }
  }

  public static function roleName(r: Role): String {
    return switch r {
      case RHead: "head";
      case RSub: "sub";
      case RBody: "body";
      case RNote: "note";
      case RNav: "nav";
      case RItem: "item";
      case RMedia: "media";
      case RVal: "val";
      case RNone: "none";
    }
  }

  public static function readRole(s: String): Null<Role> {
    return switch s {
      case "head": RHead;
      case "sub": RSub;
      case "body": RBody;
      case "note": RNote;
      case "nav": RNav;
      case "item": RItem;
      case "media": RMedia;
      case "val": RVal;
      case "none": RNone;
      default: null;
    }
  }

  public static final dirs: Array<Dir> = [DH, DV];
  public static final roles: Array<Role> =
    [RHead, RSub, RBody, RNote, RNav, RItem, RMedia, RVal, RNone];
  public static final cols: Array<Cols> = [C2, C3, C4, C6];
  public static final ranks: Array<SpaceRank> = [Micro, Inline, Within, GroupPad, Between, Sections, Page];
  // Scalar types only — composite types (TList, TRec) need JSON object format.
  public static final tys: Array<Ty> = [TInt, TStr, TBool];

  // Depth bound: composite constructors on a root-to-leaf path.
  public static final MAX_DEPTH = 4;
  // The same shape of bound for an expression, counted over XBin and XFn only,
  // and independent of MAX_DEPTH — which bounds a Val inside an XLit.
  public static final MAX_EXPR = 8;
  // The λs a document can name: one word each, so readFn round-trips them.
  public static final fns: Array<Fn> = [FIdStr, FUpper, FShowInt, FShowBool, FReadInt, FCount];
  public static final bins: Array<Bin> = [BAdd, BSub, BMul, BDiv, BMod];
  public static final slots: Array<Slot> = [SText, SLabel];

  // Digits for child positions, index = digit value. The canonical kid sort is
  // byte order, which equals digit order on [0-9A-Za-z] only — so arithmetic
  // runs base 62 and '$'/'_' (whose bytes sort out of digit order) never leave
  // the charset (editor NOTES 2026-07-27).
  static final POS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz$_";

  static inline function dv(s: String, i: Int): Int {
    return POS.indexOf(s.charAt(i));
  }

  // The fractional midpoint: a < mid(a,b) < b at the wider of the two widths.
  // Empty a prepends (floor of b/2); empty b appends (a + "5"). When B == A+1
  // the floor average IS a — the endpoint comes back, and the caller spreads
  // the parent's children instead of inventing an out-of-range digit.
  public static function mid(a: String, b: String): String {
    if (b == "") return a + "5";
    if (a == "") return halve(b);
    var n = a.length > b.length ? a.length : b.length;
    var sum = [for (_ in 0...n) 0];
    var carry = 0;
    var i = n - 1;
    while (i >= 0) {
      var t = (i < a.length ? dv(a, i) : 0) + (i < b.length ? dv(b, i) : 0) + carry;
      sum[i] = t % 62;
      carry = Std.int(t / 62);
      i--;
    }
    var out = new StringBuf();
    var r = carry;
    for (j in 0...n) {
      var t = r * 62 + sum[j];
      out.add(POS.charAt(t >> 1));
      r = t & 1;
    }
    return out.toString();
  }

  static function halve(b: String): String {
    var out = new StringBuf();
    var r = 0;
    for (i in 0...b.length) {
      var t = r * 62 + dv(b, i);
      out.add(POS.charAt(t >> 1));
      r = t & 1;
    }
    return out.toString();
  }

  // Evenly spaced two-digit positions for every child of a rebalanced parent:
  // one per child, ascending, with room at both edges and between neighbours.
  public static function spread(n: Int): Array<String> {
    return [for (i in 0...n) {
      var v = Std.int((i + 1) * 3844 / (n + 1));
      POS.charAt(Std.int(v / 62)) + '${POS.charAt(v % 62)}';
    }];
  }

  // Reorder one child of a list to a target index, recomputing positions.
  // The moved child takes the fractional midpoint of its new neighbours
  // (Ir.mid); if no room remains between them the whole list is re-spread.
  // Every other field (kind, style, role, x/y/w/h) is preserved. The list is
  // read in pos order, so `to` is a visual index, not a raw-array index.
  public static function reorderKids(kids: Array<ChildEntry>, id: NodeId, to: Int): Array<ChildEntry> {
    var sorted = [for (e in kids) e];
    sorted.sort((a, b) -> a.pos < b.pos ? -1 : (a.pos > b.pos ? 1 : 0));
    var from = -1;
    for (i in 0...sorted.length) if (sorted[i].id == id) { from = i; break; }
    if (from < 0 || from == to) return kids;
    var e = sorted[from];
    sorted.splice(from, 1);
    var at = to < 0 ? 0 : (to > sorted.length ? sorted.length : to);
    sorted.insert(at, e);
    var prev = at > 0 ? sorted[at - 1].pos : "";
    var next = at < sorted.length - 1 ? sorted[at + 1].pos : "";
    var pos = mid(prev, next);
    if (pos != prev && (next == "" || pos < next)) {
      sorted[at] = placeAt(e, pos);
      return sorted;
    }
    var even = spread(sorted.length);
    return [for (j in 0...sorted.length) placeAt(sorted[j], even[j])];
  }

  // A child with every field carried but pos — the one thing a reorder changes.
  static function placeAt(e: ChildEntry, pos: String): ChildEntry {
    return {id: e.id, pos: pos, k: e.k, style: e.style, role: e.role, x: e.x, y: e.y, w: e.w, h: e.h};
  }

  // Haxe classes have no value assignment: no internal reference ever escapes
  // the public API, so every boundary hands out a deep copy.
  public static function copyApp(a: App): App {
    return {
      v: a.v,
      cells: [for (c in a.cells) copyCell(c)],
      edges: [for (e in a.edges) copyEdge(e)],
      root: copyNode(a.root),
      clock: a.clock,
      fork: a.fork
    };
  }

  // A rebuild names the one field it changes. A caller that enumerates fields
  // in a structInit literal drops any field it forgets — silently, because a
  // defaulted field raises no compile error — which is how App.clock and
  // Cell.from disappear on an edit. Every App rebuild lives here.
  public static function withRoot(a: App, root: Node): App {
    return {
      v: a.v,
      cells: [for (c in a.cells) copyCell(c)],
      edges: [for (e in a.edges) copyEdge(e)],
      root: copyNode(root),
      clock: a.clock,
      fork: a.fork
    };
  }

  // The sanctioned assembly for a caller that holds every part: parts in, an
  // App out, deep-copied like every other boundary so nothing the caller keeps
  // is aliased by the result. A caller with five parts rebuilds here, never in
  // a structInit literal at its own seat.
  public static function app(v: Int, cells: Array<Cell>, edges: Array<EdgeData>, root: Node, ?clock: Null<String>, ?fork: Null<JsonValue>): App {
    return {
      v: v,
      cells: [for (c in cells) copyCell(c)],
      edges: [for (e in edges) copyEdge(e)],
      root: copyNode(root),
      clock: clock,
      fork: fork
    };
  }

  public static function copyCell(c: Cell): Cell {
    return {id: c.id, ty: c.ty, init: c.init == null ? null : copyVal(c.init),
      from: c.from == null ? null : copyExpr(c.from)};
  }

  public static function copyEdge(e: EdgeData): EdgeData {
    return {src: switch e.src { case SCell(_): e.src; case SField(_): e.src; }, fn: e.fn, dst: e.dst, slot: e.slot,
      anim: e.anim == null ? null : {keys: [for (k in e.anim.keys) {t: k.t, v: k.v, ease: k.ease}]}};
  }

  public static function edgeSource(e: EdgeData): String {
    return switch e.src { case SCell(id): id; case SField(name): name; }
  }

  public static function scopeId(id: String, key: String): String {
    return id + "__" + key;
  }

  public static function copyNode(n: Node): Node {
    return {id: n.id, k: copyKind(n.k), style: copyStyle(n.style), role: n.role};
  }

  // Option payloads are immutable enum values; only the holder is fresh.
  public static function copyStyle(s: Style): Style {
    return {
      align: s.align, bg: s.bg, border: s.border, family: s.family, fg: s.fg,
      measure: s.measure, motion: s.motion, pad: s.pad, radius: s.radius,
      shadow: s.shadow, step: s.step, track: s.track, weight: s.weight
    };
  }

  public static function copyVal(v: Val): Val {
    return switch v {
      case VInt(_) | VStr(_) | VBool(_): v;
      case VList(of, items): VList(of, [for (item in items) copyVal(item)]);
      case VRec(fields): {
        var m = new Map<String, Val>();
        for (k in fields.keys()) m.set(k, copyVal(fields.get(k)));
        VRec(m);
      }
    }
  }

  // A λ's payload is treated as immutable, exactly as copyEdge treats EdgeData.fn:
  // only the Val inside a literal and the sub-expressions can be reached.
  public static function copyExpr(x: Expr): Expr {
    return switch x {
      case XLit(v): XLit(copyVal(v));
      case XCell(_) | XField(_): x;
      case XBin(op, l, r): XBin(op, copyExpr(l), copyExpr(r));
      case XFn(f, of): XFn(f, copyExpr(of));
    }
  }

  static function copyAct(a: ActionData): ActionData {
    return switch a {
      case ASet(cell, to): ASet(cell, copyVal(to));
      case AIncr(_): a;
      case AToggle(path): AToggle({root: path.root, steps: path.steps.copy()});
      case AAppend(list, seq, fields):
        AAppend(list, seq, [for (f in fields) ({name: f.name, from: copyExpr(f.from)} : AField)]);
      case ADrop(list, key): ADrop(list, copyExpr(key));
      case APatch(path, to): APatch({root: path.root, steps: path.steps.copy()}, copyVal(to));
      case AMove(from, to, key, before): AMove(from, to, key, before);
    }
  }

  static function copyKind(k: NodeKind): NodeKind {
    return switch k {
      case NStack(dir, gap, kids): NStack(dir, gap, [for (kid in kids) copyEntry(kid)]);
      case NText(content): NText(content);
      case NButton(label, act): NButton(label, copyAct(act));
      case NInput(cell, placeholder): NInput(cell, placeholder);
      case NEach(src, kids): NEach(src, [for (kid in kids) copyEntry(kid)]);
      case NImg(src, alt): NImg(src, alt);
      case NGrid(c, gap, kids): NGrid(c, gap, [for (kid in kids) copyEntry(kid)]);
      case NScreen(at, kids): NScreen(at, [for (kid in kids) copyEntry(kid)]);
      case NCheckout(label, list): NCheckout(label, list);
    }
  }

  static function copyEntry(e: ChildEntry): ChildEntry {
    return {id: e.id, pos: e.pos, k: copyKind(e.k), style: copyStyle(e.style), role: e.role, x: e.x, y: e.y, w: e.w, h: e.h};
  }

  // Every node id in the document, root-first. The address space for
  // `Shell.selectByName` — a typed name selects a node iff it is in this set,
  // so the palette's text entry and the selection it lands on read one list.
  public static function nodeIds(app: App): Array<NodeId> {
    var out: Array<NodeId> = [];
    function walk(k: NodeKind) {
      switch k {
        case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids):
          for (c in kids) { out.push(c.id); walk(c.k); }
        case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _):
      }
    }
    out.push(app.root.id);
    walk(app.root.k);
    return out;
  }
}
