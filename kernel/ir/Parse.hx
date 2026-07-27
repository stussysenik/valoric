package kernel.ir;

import kernel.canonical.*;
import kernel.ir.Ir;

// Two gates. Gate 1 is shape: strict keys, exact JSON types, closed enum
// spellings, id charset, integers only. Nothing is coerced and nothing is
// defaulted — the first refusal in canonical document order is returned.
// Internally gate failures throw a Refusal; the public surface is a variant.
class Parse {
  public static function parseApp(bytes: String): Parsed {
    var doc: JsonValue;
    try {
      doc = Canonical.parse(bytes);
    } catch (e: String) {
      return PRefusal(fromCanonical(e));
    }
    try {
      return PApp(graph(app(doc)));
    } catch (r: Refusal) {
      return PRefusal(r);
    }
  }

  // Canonical.parse reports 'at <path>: <msg>' with a "$"-rooted path; the IR
  // paths are root-relative. Whole-document problems keep the path "$".
  static function fromCanonical(e: String): Refusal {
    var at = e.indexOf(": ");
    if (e.substr(0, 3) != "at " || at < 0) return {gate: G1Shape, path: "$", msg: e};
    var path = e.substring(3, at);
    var msg = e.substr(at + 2);
    if (path == "$") return {gate: G1Shape, path: "$", msg: msg};
    if (path.substr(0, 2) == "$.") return {gate: G1Shape, path: path.substr(2), msg: msg};
    return {gate: G1Shape, path: "$", msg: msg};
  }

  static function g1<T>(path: String, msg: String): T {
    throw ({gate: G1Shape, path: path, msg: msg} : Refusal);
  }

  static function g2<T>(path: String, msg: String): T {
    throw ({gate: G2Graph, path: path, msg: msg} : Refusal);
  }

  // Locals are read in canonical key order throughout, so the refusal
  // returned is the first one in document order.
  static function app(v: JsonValue): App {
    var o = obj(v, "$");
    keys(o, "", ["cells", "edges", "root", "v"]);
    var cellsJson = arr(o.get("cells"), "cells");
    var cells = [for (i in 0...cellsJson.length) cell(cellsJson[i], 'cells[$i]')];
    var edgesJson = arr(o.get("edges"), "edges");
    var edges = [for (i in 0...edgesJson.length) edge(edgesJson[i], 'edges[$i]')];
    var root = node(o.get("root"), "root");
    var ver = int(o.get("v"), "v");
    return {v: ver, cells: cells, edges: edges, root: root};
  }

  // Gate 2 is meaning: declared once, references resolved, every edge typed at
  // both ends, at most one writer per slot. Items are visited in document
  // order (cells, edges, root, v); a check that needs another key's value runs
  // after that precondition but still reports at its own path.
  static function graph(a: App): App {
    var cellTy = new Map<String, Ty>();
    for (i in 0...a.cells.length) {
      var c = a.cells[i];
      var cid: String = c.id;
      if (cellTy.exists(cid)) g2('cells[$i].id', 'cell "$cid" is already declared');
      if (Ir.tyOf(c.init) != c.ty) {
        g2('cells[$i].init',
          'cell "$cid" is ${Ir.tyName(c.ty)}, init holds ${Ir.tyName(Ir.tyOf(c.init))}');
      }
      cellTy.set(cid, c.ty);
    }

    var kinds = new Map<String, NodeKind>();
    index(a.root, kinds);

    var writer = new Map<String, Bool>();
    for (i in 0...a.edges.length) {
      var e = a.edges[i];
      var p = 'edges[$i]';
      var dst: String = e.dst;
      var src: String = e.src;
      var slot = Ir.slotName(e.slot);
      if (!kinds.exists(dst)) g2('$p.dst', 'no node named "$dst"');
      if (!cellTy.exists(src)) g2('$p.src', 'no cell named "$src"');
      var s = Ir.sig(e.fn);
      var held = cellTy.get(src);
      if (held != s.inn) {
        g2('$p.fn',
          '${Ir.fnName(e.fn)} wants ${aTy(s.inn)} source, cell "$src" holds ${Ir.tyName(held)}');
      }
      if (s.outt != Ir.slotTy(e.slot)) {
        g2('$p.slot',
          '${Ir.fnName(e.fn)} yields ${Ir.tyName(s.outt)}, slot $slot wants ${Ir.tyName(Ir.slotTy(e.slot))}');
      }
      var k = kinds.get(dst);
      if (!Ir.ownsSlot(k, e.slot)) {
        g2('$p.slot',
          'slot $slot belongs to a ${owner(e.slot)} node, node "$dst" has kind ${Ir.kindName(k)}');
      }
      var seat = '$dst\t$slot';
      if (writer.exists(seat)) g2(p, 'slot $slot of node "$dst" already has a writer');
      writer.set(seat, true);
    }

    check(a.root, "root", new Map<String, Bool>(), cellTy);
    if (a.v != 0) g2("v", 'schema version must be 0, found ${a.v}');
    return a;
  }

  // First occurrence wins; duplicates are reported by check() in tree order.
  static function index(n: Node, kinds: Map<String, NodeKind>): Void {
    var nid: String = n.id;
    if (!kinds.exists(nid)) kinds.set(nid, n.k);
    switch n.k {
      case NStack(_, _, kids): for (kid in kids) indexEntry(kid, kinds);
      case NText(_) | NButton(_, _) | NInput(_, _):
    }
  }

  static function indexEntry(e: ChildEntry, kinds: Map<String, NodeKind>): Void {
    var eid: String = e.id;
    if (!kinds.exists(eid)) kinds.set(eid, e.k);
    switch e.k {
      case NStack(_, _, kids): for (kid in kids) indexEntry(kid, kinds);
      case NText(_) | NButton(_, _) | NInput(_, _):
    }
  }

  // Per kind, keys are visited in canonical order: act before id on a button,
  // cell before id on an input, id before kids on a stack.
  static function check(n: Node, path: String, seen: Map<String, Bool>, cellTy: Map<String, Ty>): Void {
    switch n.k {
      case NStack(_, _, kids):
        dup(n, path, seen);
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy);
      case NText(_):
        dup(n, path, seen);
      case NButton(_, act):
        var cell: String = actCell(act);
        if (!cellTy.exists(cell)) g2('$path.act.cell', 'no cell named "$cell"');
        var held = cellTy.get(cell);
        switch act {
          case ASet(_, to):
            if (Ir.tyOf(to) != held) {
              g2('$path.act.to',
                'cell "$cell" is ${Ir.tyName(held)}, to holds ${Ir.tyName(Ir.tyOf(to))}');
            }
          case AToggle(_):
            if (held != TBool) g2('$path.act.cell', 'toggle needs a bool cell, "$cell" is ${Ir.tyName(held)}');
          case AIncr(_):
            if (held != TInt) g2('$path.act.cell', 'incr needs an int cell, "$cell" is ${Ir.tyName(held)}');
        }
        dup(n, path, seen);
      case NInput(cell, _):
        var cid: String = cell;
        if (!cellTy.exists(cid)) g2('$path.cell', 'no cell named "$cid"');
        var held = cellTy.get(cid);
        if (held != TStr) {
          g2('$path.cell', 'input binds cell "$cid" which is ${Ir.tyName(held)}, inputs need str');
        }
        dup(n, path, seen);
    }
  }

  static function checkEntry(e: ChildEntry, path: String, seen: Map<String, Bool>, cellTy: Map<String, Ty>): Void {
    var eid: String = e.id;
    if (seen.exists(eid)) g2('$path.id', 'node "$eid" is already declared');
    seen.set(eid, true);
    switch e.k {
      case NStack(_, _, kids):
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy);
      case NText(_):
      case NButton(_, act):
        var cell: String = actCell(act);
        if (!cellTy.exists(cell)) g2('$path.act.cell', 'no cell named "$cell"');
        var held = cellTy.get(cell);
        switch act {
          case ASet(_, to):
            if (Ir.tyOf(to) != held) {
              g2('$path.act.to',
                'cell "$cell" is ${Ir.tyName(held)}, to holds ${Ir.tyName(Ir.tyOf(to))}');
            }
          case AToggle(_):
            if (held != TBool) g2('$path.act.cell', 'toggle needs a bool cell, "$cell" is ${Ir.tyName(held)}');
          case AIncr(_):
            if (held != TInt) g2('$path.act.cell', 'incr needs an int cell, "$cell" is ${Ir.tyName(held)}');
        }
      case NInput(cell, _):
        var cid: String = cell;
        if (!cellTy.exists(cid)) g2('$path.cell', 'no cell named "$cid"');
        var held = cellTy.get(cid);
        if (held != TStr) {
          g2('$path.cell', 'input binds cell "$cid" which is ${Ir.tyName(held)}, inputs need str');
        }
    }
  }

  static function dup(n: Node, path: String, seen: Map<String, Bool>): Void {
    var nid: String = n.id;
    if (seen.exists(nid)) g2('$path.id', 'node "$nid" is already declared');
    seen.set(nid, true);
  }

  static function actCell(a: ActionData): CellId {
    return switch a {
      case ASet(cell, _): cell;
      case AToggle(cell): cell;
      case AIncr(cell): cell;
    }
  }

  static function owner(s: Slot): String {
    return switch s {
      case SText: "text";
      case SLabel: "button";
    }
  }

  static function aTy(t: Ty): String {
    return switch t {
      case TInt: "an int";
      case TStr: "a str";
      case TBool: "a bool";
    }
  }

  static function cell(v: JsonValue, path: String): Cell {
    var o = obj(v, path);
    keys(o, path, ["id", "init", "ty"]);
    var cid = id(str(o.get("id"), '$path.id'), '$path.id');
    var init = val(o.get("init"), '$path.init');
    var tyName = str(o.get("ty"), '$path.ty');
    var ty = Ir.readTy(tyName);
    if (ty == null) g1('$path.ty', 'unknown ty "$tyName"');
    return {id: cid, ty: ty, init: init};
  }

  static function edge(v: JsonValue, path: String): EdgeData {
    var o = obj(v, path);
    keys(o, path, ["dst", "fn", "slot", "src"]);
    var dst = id(str(o.get("dst"), '$path.dst'), '$path.dst');
    var fnName = str(o.get("fn"), '$path.fn');
    var fn = Ir.readFn(fnName);
    if (fn == null) g1('$path.fn', 'unknown fn "$fnName"');
    var slotName = str(o.get("slot"), '$path.slot');
    var slot = Ir.readSlot(slotName);
    if (slot == null) g1('$path.slot', 'unknown slot "$slotName"');
    var src = id(str(o.get("src"), '$path.src'), '$path.src');
    return {src: src, fn: fn, dst: dst, slot: slot};
  }

  static function node(v: JsonValue, path: String): Node {
    var o = obj(v, path);
    if (o.get("k") == null) g1(path, 'missing key "k"');
    var kName = str(o.get("k"), '$path.k');
    return switch kName {
      case "stack":
        keys(o, path, ["dir", "gap", "id", "k", "kids"]);
        var dirName = str(o.get("dir"), '$path.dir');
        var dir = Ir.readDir(dirName);
        if (dir == null) g1('$path.dir', 'unknown dir "$dirName"');
        var gapName = str(o.get("gap"), '$path.gap');
        var gap = Ir.readRank(gapName);
        if (gap == null) g1('$path.gap', 'unknown gap "$gapName"');
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]')];
        ({id: nid, k: NStack(dir, gap, kids)} : Node);
      case "text":
        keys(o, path, ["content", "id", "k"]);
        var content = str(o.get("content"), '$path.content');
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        ({id: nid, k: NText(content)} : Node);
      case "button":
        keys(o, path, ["act", "id", "k", "label"]);
        var a = act(o.get("act"), '$path.act');
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var label = str(o.get("label"), '$path.label');
        ({id: nid, k: NButton(label, a)} : Node);
      case "input":
        keys(o, path, ["cell", "id", "k", "placeholder"]);
        var cell = id(str(o.get("cell"), '$path.cell'), '$path.cell');
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var placeholder = str(o.get("placeholder"), '$path.placeholder');
        ({id: nid, k: NInput(cell, placeholder)} : Node);
      default: g1('$path.k', 'unknown kind "$kName"');
    }
  }

  static function child(v: JsonValue, path: String): ChildEntry {
    var o = obj(v, path);
    if (o.get("k") == null) g1(path, 'missing key "k"');
    var kName = str(o.get("k"), '$path.k');
    var cid = id(str(o.get("id"), '$path.id'), '$path.id');
    var pos = str(o.get("pos"), '$path.pos');
    var k = switch kName {
      case "stack":
        keys(o, path, ["dir", "gap", "id", "k", "kids", "pos"]);
        var dirName = str(o.get("dir"), '$path.dir');
        var dir = Ir.readDir(dirName);
        if (dir == null) g1('$path.dir', 'unknown dir "$dirName"');
        var gapName = str(o.get("gap"), '$path.gap');
        var gap = Ir.readRank(gapName);
        if (gap == null) g1('$path.gap', 'unknown gap "$gapName"');
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]')];
        NStack(dir, gap, kids);
      case "text":
        keys(o, path, ["content", "id", "k", "pos"]);
        var content = str(o.get("content"), '$path.content');
        NText(content);
      case "button":
        keys(o, path, ["act", "id", "k", "label", "pos"]);
        var a = act(o.get("act"), '$path.act');
        var label = str(o.get("label"), '$path.label');
        NButton(label, a);
      case "input":
        keys(o, path, ["cell", "id", "k", "placeholder", "pos"]);
        var cell = id(str(o.get("cell"), '$path.cell'), '$path.cell');
        var placeholder = str(o.get("placeholder"), '$path.placeholder');
        NInput(cell, placeholder);
      default: g1('$path.k', 'unknown kind "$kName"');
    };
    return {id: cid, pos: pos, k: k};
  }

  static function act(v: JsonValue, path: String): ActionData {
    var o = obj(v, path);
    if (o.get("a") == null) g1(path, 'missing key "a"');
    var aName = str(o.get("a"), '$path.a');
    return switch aName {
      case "set":
        keys(o, path, ["a", "cell", "to"]);
        ASet(id(str(o.get("cell"), '$path.cell'), '$path.cell'), val(o.get("to"), '$path.to'));
      case "toggle":
        keys(o, path, ["a", "cell"]);
        AToggle(id(str(o.get("cell"), '$path.cell'), '$path.cell'));
      case "incr":
        keys(o, path, ["a", "cell"]);
        AIncr(id(str(o.get("cell"), '$path.cell'), '$path.cell'));
      default: g1('$path.a', 'unknown action "$aName"');
    }
  }

  // Within one object: missing required keys first, then unknown keys — both
  // in canonical (sorted) order, so refusal choice is target-independent.
  static function keys(o: JsonObject, path: String, required: Array<String>): Void {
    var prefix = path == "" ? "" : '$path.';
    for (k in required) if (o.get(k) == null) g1(path, 'missing key "$k"');
    var found = [for (k in o.keys()) k];
    found.sort(Canonical.compareUtf8);
    for (k in found) if (required.indexOf(k) < 0) g1('$prefix$k', 'unknown key "$k"');
  }

  static function obj(v: JsonValue, path: String): JsonObject {
    if (v.kind != JObject) g1(path, 'expected an object, found ${found(v)}');
    return cast v;
  }

  static function arr(v: JsonValue, path: String): Array<JsonValue> {
    if (v.kind != JArray) g1(path, 'expected an array, found ${found(v)}');
    return v.aval;
  }

  static function str(v: JsonValue, path: String): String {
    if (v.kind != JString) g1(path, 'expected a string, found ${found(v)}');
    return v.sval;
  }

  static function int(v: JsonValue, path: String): Int {
    if (v.kind != JInt) g1(path, 'expected an integer, found ${found(v)}');
    return v.ival;
  }

  static function val(v: JsonValue, path: String): Val {
    return switch v.kind {
      case JInt: VInt(v.ival);
      case JString: VStr(v.sval);
      case JBool: VBool(v.bval);
      case JNull | JArray | JObject: g1(path, 'expected an integer, string or bool, found ${found(v)}');
    }
  }

  static function found(v: JsonValue): String {
    return switch v.kind {
      case JNull: "null";
      case JBool: "a bool";
      case JInt: "an integer";
      case JString: "a string";
      case JArray: "an array";
      case JObject: "an object";
    }
  }

  // [a-z][a-z0-9-]{0,63}
  static function id(s: String, path: String): String {
    var ok = s.length > 0 && s.length <= 64;
    if (ok) {
      var c = StringTools.fastCodeAt(s, 0);
      ok = c >= "a".code && c <= "z".code;
    }
    var i = 1;
    while (ok && i < s.length) {
      var c = StringTools.fastCodeAt(s, i);
      ok = (c >= "a".code && c <= "z".code) || (c >= "0".code && c <= "9".code) || c == "-".code;
      i++;
    }
    if (!ok) g1(path, 'id "$s" is not [a-z][a-z0-9-]{0,63}');
    return s;
  }
}
