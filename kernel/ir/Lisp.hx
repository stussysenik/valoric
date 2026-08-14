package kernel.ir;

import kernel.canonical.*;
import kernel.ir.Ir;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// The reader and the printer. One document, two surfaces: the canonical JSON
// Ser writes, and the s-expression a person types.
//
// read answers a JsonValue in exactly the shape Ser produces, so the bytes go
// on to Parse and face gate 1 and gate 2 unchanged. Nothing here decides
// whether a document is legal — a second validator beside Parse would be a
// second source of truth, and the first shape they disagreed about would be a
// document that reads one way and runs another.
//
// The forms are the palette: col, row, txt, btn, input, each, img, grid,
// screens. There is no lambda, no binding form, and no way to name a
// procedure — the evaluator is Eval, and a Lisp that could define one here
// would be a second one.
class Lisp {
  // ---- printer ------------------------------------------------------------

  public static function print(a: App): String {
    var b = new StringBuf();
    b.add("(app ");
    b.add(Std.string(a.v));
    if (a.clock != null) { b.add("\n  (clock "); b.add(sym(a.clock)); b.add(")"); }
    for (c in a.cells) { b.add("\n  "); b.add(cellS(c)); }
    for (e in a.edges) { b.add("\n  "); b.add(edgeS(e)); }
    b.add("\n");
    b.add(nodeS(a.root.id, null, a.root.style, a.root.k, 1));
    b.add(")");
    return b.toString();
  }

  static function cellS(c: Cell): String {
    var s = "(cell " + sym(c.id) + " " + tyS(c.ty);
    if (c.init != null) s += " (init " + valS(c.init) + ")";
    if (c.from != null) s += " (from " + exprS(c.from) + ")";
    return s + ")";
  }

  static function edgeS(e: EdgeData): String {
    var src = switch e.src {
      case SCell(id): sym(id);
      case SField(name): sym("." + name);
    }
    return "(edge " + src + " " + Ir.fnName(e.fn) + " " + sym(e.dst) + " " + Ir.slotName(e.slot) + ")";
  }

  static function tyS(t: Ty): String {
    return switch t {
      case TInt | TStr | TBool: Ir.tyName(t);
      case TList(of): "(list " + tyS(of) + ")";
      case TRec(fields): {
        var sorted = fields.copy();
        sorted.sort((a, b) -> Canonical.compareUtf8(a.name, b.name));
        "(rec" + [for (f in sorted) " (" + str(f.name) + " " + tyS(f.ty) + ")"].join("") + ")";
      }
    }
  }

  static function valS(v: Val): String {
    return switch v {
      case VInt(i): Std.string(i);
      case VStr(s): str(s);
      case VBool(b): b ? "true" : "false";
      case VList(of, items):
        "(list " + tyS(of) + [for (it in items) " " + valS(it)].join("") + ")";
      case VRec(fields): {
        var keys = [for (k in fields.keys()) k];
        keys.sort(Canonical.compareUtf8);
        "(rec" + [for (k in keys) " (" + str(k) + " " + valS(fields.get(k)) + ")"].join("") + ")";
      }
    }
  }

  static function exprS(x: Expr): String {
    return switch x {
      case XLit(v): "(lit " + valS(v) + ")";
      case XCell(c): "(cell " + sym(c) + ")";
      case XField(name): "(field " + str(name) + ")";
      case XBin(op, l, r): "(" + Ir.binName(op) + " " + exprS(l) + " " + exprS(r) + ")";
      case XFn(f, of): "(" + Ir.fnName(f) + " " + exprS(of) + ")";
    }
  }

  static function stepS(s: Step): String {
    return switch s {
      case PKey(k): "(key " + str(k) + ")";
      case PField(name): "(field " + str(name) + ")";
      case PRow: "(row)";
    }
  }

  static function pathS(p: Path): String {
    return "(path " + sym(p.root) + [for (s in p.steps) " " + stepS(s)].join("") + ")";
  }

  static function actS(a: ActionData): String {
    return switch a {
      case ASet(cell, to): "(set " + sym(cell) + " " + valS(to) + ")";
      case AToggle(path):
        path.steps.length == 0 ? "(toggle " + sym(path.root) + ")" : "(toggle " + pathS(path) + ")";
      case AIncr(cell): "(incr " + sym(cell) + ")";
      case AAppend(list, seq, fields):
        "(append " + sym(list) + " " + sym(seq)
          + [for (f in fields) " (f " + str(f.name) + " " + exprS(f.from) + ")"].join("") + ")";
      case ADrop(list, key): "(drop " + sym(list) + " " + exprS(key) + ")";
      case APatch(path, to): "(patch " + pathS(path) + " " + valS(to) + ")";
      case AMove(from, to, key, before):
        "(move " + sym(from) + " " + sym(to) + " " + str(key)
          + (before != null ? " " + str(before) : "") + ")";
    }
  }

  // Token names, never resolved values. An all-None style prints nothing, which
  // is the same absence Ser writes.
  static function styleS(s: Style): Null<String> {
    var parts = [];
    switch s.bg { case Some(c): parts.push("(bg " + Scale.paintName(c) + ")"); case None: }
    switch s.fg { case Some(c): parts.push("(fg " + Scale.paintName(c) + ")"); case None: }
    switch s.border {
      case Some(b): parts.push("(border " + Scale.strokeName(b.w) + " " + Scale.paintName(b.p) + ")");
      case None:
    }
    switch s.shadow { case Some(e): parts.push("(shadow " + Scale.elevName(e) + ")"); case None: }
    switch s.measure { case Some(m): parts.push("(measure " + Scale.measureName(m) + ")"); case None: }
    switch s.align { case Some(a): parts.push("(align " + Scale.alignName(a) + ")"); case None: }
    switch s.family { case Some(f): parts.push("(family " + Scale.familyName(f) + ")"); case None: }
    switch s.weight { case Some(w): parts.push("(weight " + Scale.weightName(w) + ")"); case None: }
    switch s.track { case Some(t): parts.push("(track " + Scale.trackName(t) + ")"); case None: }
    switch s.motion { case Some(m): parts.push("(motion " + Scale.motionName(m) + ")"); case None: }
    switch s.pad { case Some(r): parts.push("(pad " + Ir.rankName(r) + ")"); case None: }
    switch s.radius { case Some(r): parts.push("(radius " + Scale.radiusName(r) + ")"); case None: }
    switch s.step { case Some(t): parts.push("(step " + Scale.stepName(t) + ")"); case None: }
    return parts.length == 0 ? null : "(style " + parts.join(" ") + ")";
  }

  static function pad(d: Int): String {
    var s = "\n";
    for (_ in 0...d) s += "  ";
    return s;
  }

  static function kidsS(kids: Array<ChildEntry>, d: Int): String {
    var sorted = kids.copy();
    sorted.sort((a, b) -> Reflect.compare(a.pos, b.pos));
    return [for (k in sorted) pad(d + 1) + nodeS(k.id, k.pos, k.style, k.k, d + 1)].join("");
  }

  static function nodeS(id: NodeId, pos: Null<String>, style: Style, k: NodeKind, d: Int): String {
    var head = switch k {
      case NStack(dir, _, _): dir == DV ? "col" : "row";
      case NText(_): "txt";
      case NButton(_, _): "btn";
      case NInput(_, _): "input";
      case NEach(_, _): "each";
      case NImg(_, _): "img";
      case NGrid(_, _, _): "grid";
      case NScreen(_, _): "screens";
      case NCheckout(_, _): "checkout";
    }
    var b = new StringBuf();
    b.add("(" + head + " " + sym(id));
    if (pos != null) b.add(" (pos " + str(pos) + ")");
    var sj = styleS(style);
    if (sj != null) b.add(" " + sj);
    switch k {
      case NStack(_, gap, kids):
        b.add(" " + Ir.rankName(gap));
        b.add(kidsS(kids, d));
      case NText(content): b.add(" " + str(content));
      case NButton(label, act): b.add(" " + str(label) + " " + actS(act));
      case NInput(cell, placeholder): b.add(" " + sym(cell) + " " + str(placeholder));
      case NCheckout(label, list): b.add(" " + str(label) + " " + sym(list));
      case NEach(src, kids):
        b.add(" " + sym(src));
        b.add(kidsS(kids, d));
      case NImg(src, alt): b.add(" " + str(src) + " " + str(alt));
      case NGrid(cols, gap, kids):
        b.add(" " + Ir.colsName(cols) + " " + Ir.rankName(gap));
        b.add(kidsS(kids, d));
      case NScreen(at, kids):
        b.add(" " + sym(at));
        b.add(kidsS(kids, d));
    }
    b.add(")");
    return b.toString();
  }

  // An id is a bare word by construction ([a-z][a-z0-9-]*), so it never needs
  // quoting. Anything a document could carry that is not one is a string.
  static inline function sym(s: String): String return s;

  static function str(s: String): String {
    var b = new StringBuf();
    b.addChar('"'.code);
    for (i in 0...s.length) {
      var c = s.charCodeAt(i);
      switch c {
        case '"'.code: b.add("\\\"");
        case '\\'.code: b.add("\\\\");
        case 10: b.add("\\n");
        case 13: b.add("\\r");
        case 9: b.add("\\t");
        default:
          if (c < 32) b.add("\\u" + StringTools.hex(c, 4));
          else b.addChar(c);
      }
    }
    b.addChar('"'.code);
    return b.toString();
  }

  // ---- reader -------------------------------------------------------------

  // Answers the JSON tree Ser would have written, or throws. The throw is the
  // only refusal this file makes and it is about syntax alone; every claim
  // about legality is Parse's.
  public static function read(src: String): JsonValue {
    var p = new Rdr(src);
    var form = p.form();
    p.end();
    return app(form);
  }

  static function app(f: Sx): JsonValue {
    var l = list(f, "app");
    var m = new Map<String, JsonValue>();
    m.set("v", new JsonInt(int(l[1])));
    var cells = [], edges = [];
    var root: Null<JsonValue> = null;
    var i = 2;
    while (i < l.length) {
      var it = l[i++];
      switch head(it) {
        case "clock": m.set("clock", new JsonString(word(list(it, "clock")[1])));
        case "cell": cells.push(cell(it));
        case "edge": edges.push(edge(it));
        default: root = node(it, false);
      }
    }
    if (root == null) throw "app: no root node";
    m.set("cells", new JsonArray(cells));
    m.set("edges", new JsonArray(edges));
    m.set("root", root);
    return new JsonObject(m);
  }

  static function cell(f: Sx): JsonValue {
    var l = list(f, "cell");
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(word(l[1])));
    m.set("ty", ty(l[2]));
    for (i in 3...l.length) {
      var it = l[i];
      switch head(it) {
        case "init": m.set("init", val(list(it, "init")[1]));
        case "from": m.set("from", expr(list(it, "from")[1]));
        case var h: throw "cell: unknown part " + h;
      }
    }
    return new JsonObject(m);
  }

  static function edge(f: Sx): JsonValue {
    var l = list(f, "edge");
    var m = new Map<String, JsonValue>();
    m.set("src", new JsonString(word(l[1])));
    m.set("fn", new JsonString(word(l[2])));
    m.set("dst", new JsonString(word(l[3])));
    m.set("slot", new JsonString(word(l[4])));
    return new JsonObject(m);
  }

  static function ty(f: Sx): JsonValue {
    return switch f {
      case SWord(w): new JsonString(w);
      case SList(_):
        var l = list(f, head(f));
        var m = new Map<String, JsonValue>();
        switch head(f) {
          case "list":
            m.set("t", new JsonString("list"));
            m.set("of", ty(l[1]));
          case "rec":
            m.set("t", new JsonString("rec"));
            m.set("fields", new JsonArray([for (i in 1...l.length) {
              var p = list(l[i], head(l[i]));
              var fm = new Map<String, JsonValue>();
              fm.set("name", new JsonString(text(p[0])));
              fm.set("ty", ty(p[1]));
              new JsonObject(fm);
            }]));
          case var h: throw "ty: unknown form " + h;
        }
        new JsonObject(m);
      case SStr(_) | SInt(_): throw "ty: expected a type";
    }
  }

  static function val(f: Sx): JsonValue {
    return switch f {
      case SInt(i): new JsonInt(i);
      case SStr(s): new JsonString(s);
      case SWord("true"): new JsonBool(true);
      case SWord("false"): new JsonBool(false);
      case SWord(w): throw "val: unknown word " + w;
      case SList(_):
        var l = list(f, head(f));
        var m = new Map<String, JsonValue>();
        switch head(f) {
          case "list":
            m.set("t", new JsonString("list"));
            m.set("of", ty(l[1]));
            m.set("items", new JsonArray([for (i in 2...l.length) val(l[i])]));
          case "rec":
            m.set("t", new JsonString("rec"));
            m.set("fields", new JsonArray([for (i in 1...l.length) {
              var p = list(l[i], head(l[i]));
              var fm = new Map<String, JsonValue>();
              fm.set("k", new JsonString(text(p[0])));
              fm.set("v", val(p[1]));
              new JsonObject(fm);
            }]));
          case var h: throw "val: unknown form " + h;
        }
        new JsonObject(m);
    }
  }

  static function expr(f: Sx): JsonValue {
    var l = list(f, head(f));
    var h = head(f);
    var m = new Map<String, JsonValue>();
    if (Ir.readBin(h) != null) {
      m.set("op", new JsonString(h));
      m.set("l", expr(l[1]));
      m.set("r", expr(l[2]));
      return new JsonObject(m);
    }
    switch h {
      case "lit": m.set("lit", val(l[1]));
      case "cell": m.set("cell", new JsonString(word(l[1])));
      case "field": m.set("field", new JsonString(text(l[1])));
      default:
        m.set("fn", new JsonString(h));
        m.set("of", expr(l[1]));
    }
    return new JsonObject(m);
  }

  static function step(f: Sx): JsonValue {
    var l = list(f, head(f));
    var m = new Map<String, JsonValue>();
    switch head(f) {
      case "key": m.set("k", new JsonString("key")); m.set("v", new JsonString(text(l[1])));
      case "field": m.set("k", new JsonString("field")); m.set("v", new JsonString(text(l[1])));
      case "row": m.set("k", new JsonString("row")); m.set("v", new JsonString(""));
      case var h: throw "step: unknown form " + h;
    }
    return new JsonObject(m);
  }

  static function path(f: Sx): JsonValue {
    var l = list(f, "path");
    var m = new Map<String, JsonValue>();
    m.set("root", new JsonString(word(l[1])));
    m.set("steps", new JsonArray([for (i in 2...l.length) step(l[i])]));
    return new JsonObject(m);
  }

  static function act(f: Sx): JsonValue {
    var l = list(f, head(f));
    var h = head(f);
    var m = new Map<String, JsonValue>();
    m.set("a", new JsonString(h));
    switch h {
      case "set":
        m.set("cell", new JsonString(word(l[1])));
        m.set("to", val(l[2]));
      case "toggle":
        // A cell is the degenerate path and says so, exactly as Ser writes it.
        switch l[1] {
          case SWord(w): m.set("cell", new JsonString(w));
          default: m.set("path", path(l[1]));
        }
      case "incr": m.set("cell", new JsonString(word(l[1])));
      case "append":
        m.set("list", new JsonString(word(l[1])));
        m.set("seq", new JsonString(word(l[2])));
        m.set("fields", new JsonArray([for (i in 3...l.length) {
          var p = list(l[i], "f");
          var fm = new Map<String, JsonValue>();
          fm.set("name", new JsonString(text(p[1])));
          fm.set("from", expr(p[2]));
          new JsonObject(fm);
        }]));
      case "drop":
        m.set("list", new JsonString(word(l[1])));
        m.set("key", expr(l[2]));
      case "patch":
        m.set("path", path(l[1]));
        m.set("to", val(l[2]));
      case "move":
        m.set("from", new JsonString(word(l[1])));
        m.set("to", new JsonString(word(l[2])));
        m.set("key", new JsonString(text(l[3])));
        if (l.length > 4) m.set("before", new JsonString(text(l[4])));
      case var o: throw "act: unknown form " + o;
    }
    return new JsonObject(m);
  }

  static function style(f: Sx): JsonValue {
    var l = list(f, "style");
    var m = new Map<String, JsonValue>();
    for (i in 1...l.length) {
      var p = list(l[i], head(l[i]));
      var k = head(l[i]);
      if (k == "border") {
        var bm = new Map<String, JsonValue>();
        bm.set("w", new JsonString(word(p[1])));
        bm.set("p", new JsonString(word(p[2])));
        m.set("border", new JsonObject(bm));
      } else {
        m.set(k, new JsonString(word(p[1])));
      }
    }
    return new JsonObject(m);
  }

  static function node(f: Sx, kid: Bool): JsonValue {
    var l = list(f, head(f));
    var h = head(f);
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(word(l[1])));
    var i = 2;
    if (i < l.length && head(l[i]) == "pos") { m.set("pos", new JsonString(text(list(l[i], "pos")[1]))); i++; }
    if (i < l.length && head(l[i]) == "style") { m.set("style", style(l[i])); i++; }
    inline function kids() {
      m.set("kids", new JsonArray([for (j in i...l.length) node(l[j], true)]));
    }
    switch h {
      case "col" | "row":
        m.set("k", new JsonString("stack"));
        m.set("dir", new JsonString(h == "col" ? "v" : "h"));
        m.set("gap", new JsonString(word(l[i++])));
        kids();
      case "txt":
        m.set("k", new JsonString("text"));
        m.set("content", new JsonString(text(l[i++])));
      case "btn":
        m.set("k", new JsonString("button"));
        m.set("label", new JsonString(text(l[i++])));
        m.set("act", act(l[i++]));
      case "input":
        m.set("k", new JsonString("input"));
        m.set("cell", new JsonString(word(l[i++])));
        m.set("placeholder", new JsonString(text(l[i++])));
      case "each":
        m.set("k", new JsonString("each"));
        m.set("src", new JsonString(word(l[i++])));
        kids();
      case "img":
        m.set("k", new JsonString("img"));
        m.set("src", new JsonString(text(l[i++])));
        m.set("alt", new JsonString(text(l[i++])));
      case "grid":
        m.set("k", new JsonString("grid"));
        m.set("cols", new JsonString(word(l[i++])));
        m.set("gap", new JsonString(word(l[i++])));
        kids();
      case "screens":
        m.set("k", new JsonString("screen"));
        m.set("at", new JsonString(word(l[i++])));
        kids();
      case var o: throw "node: unknown form " + o;
    }
    if (kid && !m.exists("pos")) throw "node: a child states its pos";
    return new JsonObject(m);
  }

  // ---- s-expression surface ----------------------------------------------

  static function list(f: Sx, what: String): Array<Sx> {
    return switch f {
      case SList(items): items;
      default: throw what + ": expected a form";
    }
  }

  static function head(f: Sx): String {
    return switch f {
      case SList(items) if (items.length > 0):
        switch items[0] { case SWord(w): w; case SStr(s): s; default: ""; }
      case SWord(w): w;
      default: "";
    }
  }

  // A grid's column count is a closed word that happens to read as a number
  // ("2".."6"), so the tokenizer hands it back as an integer. The word position
  // takes it as written — the enum spelling is what Parse checks against.
  static function word(f: Sx): String {
    return switch f {
      case SWord(w): w;
      case SStr(s): s;
      case SInt(i): Std.string(i);
      default: throw "expected a word";
    }
  }

  static function text(f: Sx): String {
    return switch f { case SStr(s): s; case SWord(w): w; default: throw "expected a string"; }
  }

  static function int(f: Sx): Int {
    return switch f { case SInt(i): i; default: throw "expected an integer"; }
  }
}

enum Sx {
  SList(items: Array<Sx>);
  SWord(w: String);
  SStr(s: String);
  SInt(i: Int);
}

// A reader over the text. Whitespace and ; comments separate; everything else
// is a paren, a string, or a word.
private class Rdr {
  var s: String;
  var i: Int;

  public function new(src: String) { s = src; i = 0; }

  public function form(): Sx {
    skip();
    if (i >= s.length) throw "read: end of input";
    var c = s.charCodeAt(i);
    if (c == ')'.code) throw "read: unbalanced )";
    if (c == '('.code) {
      i++;
      var items = [];
      while (true) {
        skip();
        if (i >= s.length) throw "read: unbalanced (";
        if (s.charCodeAt(i) == ')'.code) { i++; break; }
        items.push(form());
      }
      return SList(items);
    }
    if (c == '"'.code) return SStr(readStr());
    var start = i;
    while (i < s.length) {
      var d = s.charCodeAt(i);
      if (d <= 32 || d == '('.code || d == ')'.code || d == ';'.code) break;
      i++;
    }
    var w = s.substr(start, i - start);
    var n = Std.parseInt(w);
    // parseInt reads a leading number out of a word, so the word only counts as
    // an integer when nothing else is in it.
    if (n != null && Std.string(n) == w) return SInt(n);
    return SWord(w);
  }

  public function end(): Void {
    skip();
    if (i < s.length) throw "read: trailing input at " + i;
  }

  function skip(): Void {
    while (i < s.length) {
      var c = s.charCodeAt(i);
      if (c <= 32) { i++; continue; }
      if (c == ';'.code) { while (i < s.length && s.charCodeAt(i) != 10) i++; continue; }
      break;
    }
  }

  function readStr(): String {
    i++; // opening quote
    var b = new StringBuf();
    while (true) {
      if (i >= s.length) throw "read: unterminated string";
      var c = s.charCodeAt(i++);
      if (c == '"'.code) break;
      if (c != '\\'.code) { b.addChar(c); continue; }
      var e = s.charCodeAt(i++);
      switch e {
        case 'n'.code: b.addChar(10);
        case 'r'.code: b.addChar(13);
        case 't'.code: b.addChar(9);
        case 'u'.code:
          var hex = s.substr(i, 4); i += 4;
          b.addChar(Std.parseInt("0x" + hex));
        default: b.addChar(e);
      }
    }
    return b.toString();
  }
}
