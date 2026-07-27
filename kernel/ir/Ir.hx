package kernel.ir;

// [a-z][a-z0-9-]{0,63}; unique per tree
abstract NodeId(String) from String to String {}

// same charset; separate namespace; unique per app
abstract CellId(String) from String to String {}

enum Dir { DH; DV; }

// names ARE the ds tokens.json space ranks
enum SpaceRank { Micro; Inline; Within; GroupPad; Between; Sections; Page; }

enum Ty { TInt; TStr; TBool; }

enum Fn { FIdStr; FUpper; FShowInt; FShowBool; }

enum Slot { SText; SLabel; }

// payload carries its own type: a mismatched Val is unrepresentable
enum Val { VInt(i: Int); VStr(s: String); VBool(b: Bool); }

enum ActionData {
  ASet(cell: CellId, to: Val);
  AToggle(cell: CellId);
  AIncr(cell: CellId);
}

// A child with a stable identity, a fractional position for ordering, and a
// node kind. The pos field is a base-64 fraction between neighbors — only the
// moved child's pos changes on reorder (single Set patch in the ledger).
@:structInit class ChildEntry {
  public var id: NodeId;
  public var pos: String;
  public var k: NodeKind;
}

enum NodeKind {
  NStack(dir: Dir, gap: SpaceRank, kids: Array<ChildEntry>);
  NText(content: String);
  NButton(label: String, act: ActionData);
  NInput(cell: CellId, placeholder: String);
}

@:structInit class Cell {
  public var id: CellId;
  public var ty: Ty;
  public var init: Val;
}

@:structInit class EdgeData {
  public var src: CellId;
  public var fn: Fn;
  public var dst: NodeId;
  public var slot: Slot;
}

@:structInit class Node {
  public var id: NodeId;
  public var k: NodeKind;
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

typedef Proposer = String->Refusal->String;

enum Repaired { RApp(app: App, attempts: Int); RTrail(trail: Array<Refusal>); }

class Ir {
  public static function sig(f: Fn): {inn: Ty, outt: Ty} {
    return switch f {
      case FIdStr: {inn: TStr, outt: TStr};
      case FUpper: {inn: TStr, outt: TStr};
      case FShowInt: {inn: TInt, outt: TStr};
      case FShowBool: {inn: TBool, outt: TStr};
    }
  }

  public static function slotTy(s: Slot): Ty {
    return switch s {
      case SText: TStr;
      case SLabel: TStr;
    }
  }

  public static function tyOf(v: Val): Ty {
    return switch v {
      case VInt(_): TInt;
      case VStr(_): TStr;
      case VBool(_): TBool;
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
    }
  }

  public static function kindName(k: NodeKind): String {
    return switch k {
      case NStack(_, _, _): "stack";
      case NText(_): "text";
      case NButton(_, _): "button";
      case NInput(_, _): "input";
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
    }
  }

  public static function fnName(f: Fn): String {
    return switch f {
      case FIdStr: "id-str";
      case FUpper: "upper";
      case FShowInt: "show-int";
      case FShowBool: "show-bool";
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
  public static final ranks: Array<SpaceRank> = [Micro, Inline, Within, GroupPad, Between, Sections, Page];
  public static final tys: Array<Ty> = [TInt, TStr, TBool];
  public static final fns: Array<Fn> = [FIdStr, FUpper, FShowInt, FShowBool];
  public static final slots: Array<Slot> = [SText, SLabel];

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
    return {id: c.id, ty: c.ty, init: c.init};
  }

  public static function copyEdge(e: EdgeData): EdgeData {
    return {src: e.src, fn: e.fn, dst: e.dst, slot: e.slot};
  }

  public static function copyNode(n: Node): Node {
    return {id: n.id, k: copyKind(n.k)};
  }

  // Val and ActionData are enums: payloads are immutable, sharing is safe.
  static function copyKind(k: NodeKind): NodeKind {
    return switch k {
      case NStack(dir, gap, kids): NStack(dir, gap, [for (kid in kids) copyEntry(kid)]);
      case NText(content): NText(content);
      case NButton(label, act): NButton(label, act);
      case NInput(cell, placeholder): NInput(cell, placeholder);
    }
  }

  static function copyEntry(e: ChildEntry): ChildEntry {
    return {id: e.id, pos: e.pos, k: copyKind(e.k)};
  }
}
