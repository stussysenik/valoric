package kernel.ir;

import kernel.canonical.Canonical;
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

// An operand is closed: a literal written into the document, a cell read at
// evaluation time, or a field of the enclosing repeater's item. Nothing else
// can be compared against or built from. A field is legal only where such an
// item exists — pressed outside a repeater, it refuses.
enum Operand { OLit(v: Val); OCell(c: CellId); OField(name: String); }

// field == to. One comparator: a filter tests identity of a field against an
// operand, and the field's type decides what equality means.
@:structInit class Pred {
  public var field: String;
  public var to: Operand;
}

// The collection λs carry a payload, so they have no single-word wire form yet:
// readFn refuses them and no parsed document can hold one. They are reachable
// from a built App, which is what the typing rules are stated over.
enum Fn {
  FIdStr; FUpper; FShowInt; FShowBool;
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
  public var from: Operand;
}

// A payload is a literal only where nothing else could be meant. Append builds
// its record from operands, drop names its row by one, and toggle flips a bool
// at a path — so "add what was typed" and "drop this row" are sayable.
enum ActionData {
  ASet(cell: CellId, to: Val);
  AToggle(path: Path);
  AIncr(cell: CellId);
  AAppend(list: CellId, seq: CellId, fields: Array<AField>);
  ADrop(list: CellId, key: Operand);
  APatch(path: Path, to: Val);
  AMove(from: CellId, to: CellId, key: String, before: Null<String>);
}

// A child with a stable identity, a fractional position for ordering, and a
// node kind. The pos field is a base-64 fraction between neighbors — only the
// moved child's pos changes on reorder (single Set patch in the ledger).
@:structInit class ChildEntry {
  public var id: NodeId;
  public var pos: String;
  public var k: NodeKind;
  public var style: Style = {};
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
}

@:structInit class Cell {
  public var id: CellId;
  public var ty: Ty;
  public var init: Val;
}

@:structInit class EdgeData {
  public var src: Source;
  public var fn: Fn;
  public var dst: NodeId;
  public var slot: Slot;
}

@:structInit class Node {
  public var id: NodeId;
  public var k: NodeKind;
  public var style: Style = {};
}

@:structInit class App {
  public var v: Int; // schema version; exactly 0
  public var cells: Array<Cell>;
  public var edges: Array<EdgeData>;
  public var root: Node;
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

// What the loop needs next, as data. NAsk names the bytes and the refusal a
// proposer must answer, plus the state to hand back — so the attempt bound
// and the identical-bytes stop live in the policy, never in a driver.
enum Next { NDone(r: Repaired); NAsk(bytes: String, why: Refusal, at: Mend); }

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
            // A cell operand is typed by gate 2, which alone holds the cell
            // table; a field operand by gate 2, which alone knows the repeater.
            case OCell(_) | OField(_): COk(inn);
            case OLit(v): eqTy(tyOf(v), t)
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

  // Stable by construction: the authored index breaks every tie, so a sort
  // never reorders items its field cannot distinguish. Order is data.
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

  // Gate 2 admits a sort only on a scalar field of a record element, so
  // anything else is indistinguishable and keeps its authored position.
  static function cmpVal(a: Null<Val>, b: Null<Val>): Int {
    if (a == null || b == null) return 0;
    return switch [a, b] {
      case [VInt(x), VInt(y)]: x < y ? -1 : (x > y ? 1 : 0);
      case [VStr(x), VStr(y)]: Canonical.compareUtf8(x, y);
      case [VBool(x), VBool(y)]: x == y ? 0 : (x ? 1 : -1);
      case [_, _]: 0;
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
      case "count": FCount;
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

  public static final dirs: Array<Dir> = [DH, DV];
  public static final cols: Array<Cols> = [C2, C3, C4, C6];
  public static final ranks: Array<SpaceRank> = [Micro, Inline, Within, GroupPad, Between, Sections, Page];
  // Scalar types only — composite types (TList, TRec) need JSON object format.
  public static final tys: Array<Ty> = [TInt, TStr, TBool];

  // Depth bound: composite constructors on a root-to-leaf path.
  public static final MAX_DEPTH = 4;
  // The λs a document can name: one word each, so readFn round-trips them.
  public static final fns: Array<Fn> = [FIdStr, FUpper, FShowInt, FShowBool, FCount];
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

  // Haxe classes have no value assignment: no internal reference ever escapes
  // the public API, so every boundary hands out a deep copy.
  public static function copyApp(a: App): App {
    return {
      v: a.v,
      cells: [for (c in a.cells) copyCell(c)],
      edges: [for (e in a.edges) copyEdge(e)],
      root: copyNode(a.root)
    };
  }

  public static function copyCell(c: Cell): Cell {
    return {id: c.id, ty: c.ty, init: copyVal(c.init)};
  }

  public static function copyEdge(e: EdgeData): EdgeData {
    return {src: switch e.src { case SCell(_): e.src; case SField(_): e.src; }, fn: e.fn, dst: e.dst, slot: e.slot};
  }

  public static function edgeSource(e: EdgeData): String {
    return switch e.src { case SCell(id): id; case SField(name): name; }
  }

  public static function scopeId(id: String, key: String): String {
    return id + "__" + key;
  }

  public static function copyNode(n: Node): Node {
    return {id: n.id, k: copyKind(n.k), style: copyStyle(n.style)};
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

  static function copyOperand(o: Operand): Operand {
    return switch o {
      case OLit(v): OLit(copyVal(v));
      case OCell(_) | OField(_): o;
    }
  }

  static function copyAct(a: ActionData): ActionData {
    return switch a {
      case ASet(cell, to): ASet(cell, copyVal(to));
      case AIncr(_): a;
      case AToggle(path): AToggle({root: path.root, steps: path.steps.copy()});
      case AAppend(list, seq, fields):
        AAppend(list, seq, [for (f in fields) ({name: f.name, from: copyOperand(f.from)} : AField)]);
      case ADrop(list, key): ADrop(list, copyOperand(key));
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
    }
  }

  static function copyEntry(e: ChildEntry): ChildEntry {
    return {id: e.id, pos: e.pos, k: copyKind(e.k), style: copyStyle(e.style)};
  }
}
