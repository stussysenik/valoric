package ui;

import kernel.ir.Ir;
import kernel.eval.Eval;
import ui.Backend;

// A pointer region. Children come before parents in the hit list, so the
// first match walking forward is the innermost node under the cursor.
typedef Hit = {id: NodeId, x: Int, y: Int, w: Int, h: Int};

// The intermediate the projection folds through: geometry with no colour and
// no drawing. Layout is decided once, then painted once — so "where is node
// N" (hit testing, accessibility, selection) and "what does node N look like"
// read from the same numbers instead of two drifting copies.
@:structInit class Lay {
  public var n: Node;
  public var x: Int;
  public var y: Int;
  public var w: Int;
  public var h: Int;
  public var kids: Array<Lay>;
}

// A value the document carries, named by what it is and read at what it says
// now — the words the inspector already uses, never an identifier.
@:structInit class Held {
  public var id: CellId;
  public var name: String;
  public var v: String;
}

// One relation between a value and a part. `into` is its direction: the part
// receives the value, or the part writes it.
@:structInit class Wire {
  public var v: Int;      // index into Flow.vals
  public var p: Int;      // index into Flow.parts
  public var into: Bool;
}

// The logic the document holds, as data: what it carries, what touches it,
// and the relations between the two. Read from the same App the artboard
// draws, so the two pages cannot state different logic.
@:structInit class Flow {
  public var vals: Array<Held>;
  public var parts: Array<Node>;
  public var wires: Array<Wire>;
}

// The projection: App -> Frame. Pure — no DOM, no clock, no backend call,
// text advance injected as `m`. That purity is the whole reason a canvas can
// be golden-tested at all: same document in, same bytes out, on every target.
class Project {
  // Takes the *evaluated* document: what the stage shows is the app running,
  // with live slot values, not a still picture of its source. Rt is a value,
  // so the fold stays pure and golden-testable.
  public static function project(rt: Rt, sel: Null<NodeId>, vw: Int, vh: Int,
      m: Measure): {frame: Frame, hits: Array<Hit>} {
    var pad = Tok.space(Sections);
    var inner = Tok.space(GroupPad);
    var root = lay(rt, rt.app.root, pad + inner, pad + inner, m);

    var cmds: Array<DrawCmd> = [];
    cmds.push(DRect(0, 0, vw, vh, CDesk, null, RNone));
    dots(cmds, vw, vh);
    cmds.push(DRect(pad, pad, root.w + inner * 2, root.h + inner * 2,
      CRaised, CHair, RL));
    paint(rt, cmds, root, sel);

    var hits: Array<Hit> = [];
    collect(root, hits);
    return {frame: {w: vw, h: vh, cmds: cmds}, hits: hits};
  }

  // --- logic --------------------------------------------------------------

  // A part enters the graph by touching a value, never by existing: the shape
  // of the document is the artboard's subject, its logic is this page's. Both
  // directions are read off the document — an edge feeds a part, a press or a
  // field writes a value — so the wires are the grammar's, not a drawing's.
  public static function flow(rt: Rt): Flow {
    var vals: Array<Held> = [];
    for (c in rt.app.cells) {
      var v = Eval.cellVal(rt, c.id);
      vals.push({id: c.id, name: Say.thing(rt, c.id), v: v == null ? "—" : Say.show(v)});
    }

    var parts: Array<Node> = [];
    var wires: Array<Wire> = [];
    function seat(n: Node): Int {
      for (i in 0...parts.length) if ((parts[i].id : String) == (n.id : String)) return i;
      parts.push(n);
      return parts.length - 1;
    }
    function held(c: CellId): Int {
      for (i in 0...vals.length) if ((vals[i].id : String) == (c : String)) return i;
      return -1;
    }

    for (n in order(rt.app)) {
      var writes: Null<CellId> = switch n.k {
        case NButton(_, ASet(c, _)) | NButton(_, AToggle(c)) | NButton(_, AIncr(c)): c;
        case NInput(c, _): c;
        case _: null;
      }
      if (writes != null) {
        var i = held(writes);
        if (i >= 0) wires.push({v: i, p: seat(n), into: false});
      }
      for (e in rt.app.edges) {
        if ((e.dst : String) != (n.id : String)) continue;
        var i = held(e.src);
        if (i >= 0) wires.push({v: i, p: seat(n), into: true});
      }
    }
    return {vals: vals, parts: parts, wires: wires};
  }

  // The logic page's scene, on the same lattice as the artboard: values in the
  // near column, the parts that touch them in the far one, one wire between
  // each pair. A document that carries nothing draws the lattice alone — the
  // region's structure with zero rows, which is the empty state.
  public static function graph(rt: Rt, vw: Int, vh: Int, m: Measure): Frame {
    var cmds: Array<DrawCmd> = [];
    cmds.push(DRect(0, 0, vw, vh, CDesk, null, RNone));
    dots(cmds, vw, vh);

    var f = flow(rt);
    var pad = Tok.space(Sections);
    var gap = Tok.space(GroupPad);
    var rh = Tok.line(TrLabel) + Tok.space(Within) * 2;
    var pitch = rh + Tok.space(Between);
    var mid = Std.int(rh / 2);

    var vwid = 0;
    for (h in f.vals) {
      var w = m(h.name, TrLabel) + Tok.space(Between) + m(h.v, TrMono);
      if (w > vwid) vwid = w;
    }
    vwid += gap * 2;
    var pwid = 0;
    for (n in f.parts) {
      var w = m(Say.kind(n), TrLabel);
      if (w > pwid) pwid = w;
    }
    pwid += gap * 2;

    var vx = pad;
    var px = vx + vwid + Tok.space(Page) * 2;   // the span the wires cross

    // Wires first: they run under the boxes they join, so a box is never cut.
    for (w in f.wires) {
      var y1 = pad + w.v * pitch + mid;
      var y2 = pad + w.p * pitch + mid;
      cmds.push(DLine(vx + vwid, y1, px, y2, CHair));
      // the end that receives carries the mark, so direction is read from the
      // geometry rather than from a second colour
      var d = Tok.space(Micro) * 2;
      var ex = w.into ? px : vx + vwid;
      var ey = w.into ? y2 : y1;
      cmds.push(DRect(ex - Std.int(d / 2), ey - Std.int(d / 2), d, d, CTextDim, null, RFull));
    }

    for (i in 0...f.vals.length) {
      var y = pad + i * pitch;
      var t = f.vals[i].v;
      cmds.push(DRect(vx, y, vwid, rh, CRaised, CHair, RS));
      cmds.push(DText(vx + gap, base(y + Tok.space(Within), TrLabel),
        f.vals[i].name, TrLabel, CText));
      cmds.push(DText(vx + vwid - gap - m(t, TrMono),
        base(y + Tok.space(Within), TrMono), t, TrMono, CTextDim));
    }
    for (j in 0...f.parts.length) {
      var y = pad + j * pitch;
      cmds.push(DRect(px, y, pwid, rh, CRaised, CHair, RS));
      cmds.push(DText(px + gap, base(y + Tok.space(Within), TrLabel),
        Say.kind(f.parts[j]), TrLabel, CText));
    }
    return {w: vw, h: vh, cmds: cmds};
  }

  // --- geometry -----------------------------------------------------------

  // Live text: a slot the evaluator has written wins over the authored value,
  // because the stage shows the app as it is now, not as it was written.
  public static function textOf(rt: Rt, n: Node): String {
    return switch n.k {
      case NText(content):
        var live = Eval.slotVal(rt, n.id, SText);
        live != null ? live : content;
      case NButton(label, _):
        var live = Eval.slotVal(rt, n.id, SLabel);
        live != null ? live : label;
      case NInput(_, placeholder): placeholder;
      case NStack(_, _, _): "";
    }
  }

  static function lay(rt: Rt, n: Node, x: Int, y: Int, m: Measure): Lay {
    return switch n.k {
      case NStack(dir, gap, kids):
        var g = Tok.space(gap);
        var laid: Array<Lay> = [];
        var cx = x;
        var cy = y;
        var w = 0;
        var h = 0;
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        for (k in sorted) {
          var kn: Node = {id: k.id, k: k.k};
          var l = lay(rt, kn, cx, cy, m);
          laid.push(l);
          switch dir {
            case DH:
              cx += l.w + g;
              w = cx - x - g;
              h = Std.int(Math.max(h, l.h));
            case DV:
              cy += l.h + g;
              h = cy - y - g;
              w = Std.int(Math.max(w, l.w));
          }
        }
        ({n: n, x: x, y: y, w: w < 0 ? 0 : w, h: h < 0 ? 0 : h, kids: laid} : Lay);

      case NText(_):
        ({n: n, x: x, y: y, w: m(textOf(rt, n), TrBody), h: Tok.line(TrBody), kids: []} : Lay);

      case NButton(_, _):
        var padx = Tok.space(GroupPad);
        var pady = Tok.space(Within);
        ({
          n: n, x: x, y: y,
          w: m(textOf(rt, n), TrLabel) + padx * 2,
          h: Tok.line(TrLabel) + pady * 2,
          kids: []
        } : Lay);

      case NInput(_, _):
        var padx = Tok.space(GroupPad);
        var pady = Tok.space(Within);
        // an empty placeholder must still be a field you can see: the floor
        // is a lattice multiple, not a magic width
        var minw = Tok.space(Page) * 2;
        var tw = m(textOf(rt, n), TrBody) + padx * 2;
        ({
          n: n, x: x, y: y,
          w: tw > minw ? tw : minw,
          h: Tok.line(TrBody) + pady * 2,
          kids: []
        } : Lay);
    }
  }

  // --- painting -----------------------------------------------------------

  static function paint(rt: Rt, cmds: Array<DrawCmd>, l: Lay, sel: Null<NodeId>): Void {
    if (isSel(l, sel)) {
      // wash first: it sits under the node it marks, never over it
      var o = Tok.space(Micro);
      cmds.push(DRect(l.x - o, l.y - o, l.w + o * 2, l.h + o * 2,
        CGrammarSoft, CGrammar, RS));
    }
    switch l.n.k {
      case NStack(_, _, _):
        for (k in l.kids) paint(rt, cmds, k, sel);

      case NText(_):
        cmds.push(DText(l.x, base(l.y, TrBody), textOf(rt, l.n), TrBody, CText));

      case NButton(_, _):
        cmds.push(DRect(l.x, l.y, l.w, l.h, CDesk, CHair, RM));
        cmds.push(DText(l.x + Tok.space(GroupPad),
          base(l.y + Tok.space(Within), TrLabel), textOf(rt, l.n), TrLabel, CText));

      case NInput(_, _):
        cmds.push(DRect(l.x, l.y, l.w, l.h, CDesk, CHair, RS));
        cmds.push(DText(l.x + Tok.space(GroupPad),
          base(l.y + Tok.space(Within), TrBody), textOf(rt, l.n), TrBody, CTextDim));
    }
    if (isSel(l, sel)) {
      // ring last: selection is the topmost thing on the stage
      var o = Tok.space(Inline);
      cmds.push(DRect(l.x - o, l.y - o, l.w + o * 2, l.h + o * 2,
        null, CRing, RS));
    }
  }

  // The desk texture: a dot lattice on the page rank, so the workbench reads
  // as a surface rather than a void.
  static function dots(cmds: Array<DrawCmd>, vw: Int, vh: Int): Void {
    var g = Tok.space(Page);
    var s = Tok.space(Micro);
    var y = g;
    while (y < vh) {
      var x = g;
      while (x < vw) {
        cmds.push(DRect(x, y, s, s, CDot, null, RFull));
        x += g;
      }
      y += g;
    }
  }

  // Alphabetic baseline inside a line box: half the leading above the glyphs.
  static function base(y: Int, t: TypeRole): Int {
    return y + Std.int((Tok.line(t) + Tok.size(t)) / 2);
  }

  static function isSel(l: Lay, sel: Null<NodeId>): Bool {
    return sel != null && (l.n.id : String) == (sel : String);
  }

  // --- hits ---------------------------------------------------------------

  static function collect(l: Lay, out: Array<Hit>): Void {
    for (k in l.kids) collect(k, out);   // children first = front to back
    out.push({id: l.n.id, x: l.x, y: l.y, w: l.w, h: l.h});
  }

  public static function at(hits: Array<Hit>, x: Int, y: Int): Null<NodeId> {
    for (h in hits)
      if (x >= h.x && x < h.x + h.w && y >= h.y && y < h.y + h.h) return h.id;
    return null;
  }

  // Document order (parents before children) — the order the accessible list
  // and keyboard traversal walk the stage in.
  public static function order(doc: App): Array<Node> {
    var out: Array<Node> = [];
    walk(doc.root, out);
    return out;
  }

  static function walk(n: Node, out: Array<Node>): Void {
    out.push(n);
    switch n.k {
      case NStack(_, _, kids): for (k in kids) walkEntry(k, out);
      case NText(_): {}
      case NButton(_, _): {}
      case NInput(_, _): {}
    }
  }

  static function walkEntry(e: ChildEntry, out: Array<Node>): Void {
    out.push({id: e.id, k: e.k});
    switch e.k {
      case NStack(_, _, kids): for (k in kids) walkEntry(k, out);
      case NText(_): {}
      case NButton(_, _): {}
      case NInput(_, _): {}
    }
  }

  public static function pressable(n: Node): Bool {
    return switch n.k {
      case NButton(_, _): true;
      case NStack(_, _, _): false;
      case NText(_): false;
      case NInput(_, _): false;
    }
  }

  // A text ruler with no font engine behind it: fixed advance per role, so
  // tests measure the projection instead of the platform's font stack.
  public static function stub(): Measure {
    return function(s: String, role: TypeRole): Int {
      var adv = switch role {
        case TrBody: Tok.space(Within);
        case TrLabel: Tok.space(Inline) + Tok.space(Micro);
        case TrMono: Tok.space(Within);
      }
      return s.length * adv;
    }
  }
}

// Chrome vocabulary. Three string kinds and no others (CLAUDE.md §Face Law):
// a noun for what a thing is, a value for what is true now, a label for a
// property. Every string is read off the document, so none can drift from the
// artifact it names, and the IR's words never leave the compiler.
class Say {
  static final MAX = 32;   // chrome string ceiling, in characters

  public static function kind(n: Node): String {
    return switch n.k {
      case NStack(dir, _, _): dir == DV ? "Column" : "Row";
      case NText(_): "Label";
      case NButton(_, _): "Button";
      case NInput(_, _): "Field";
    }
  }

  // What the part reads right now; a container reads its child count.
  public static function val(rt: Rt, n: Node): String {
    return switch n.k {
      case NStack(_, _, kids): Std.string(kids.length);
      case NText(_) | NButton(_, _) | NInput(_, _): clip(Project.textOf(rt, n));
    }
  }

  // Inspector contents: [label, value] pairs, in a fixed order per kind.
  public static function rows(rt: Rt, n: Node): Array<Array<String>> {
    return switch n.k {
      case NStack(dir, gap, kids): [
        ["Axis", dir == DV ? "Vertical" : "Horizontal"],
        ["Gap", Std.string(Tok.space(gap))],
        ["Items", Std.string(kids.length)]
      ];
      case NText(_):
        var src = feeds(rt, n.id, SText);
        var out = [["Text", clip(Project.textOf(rt, n))]];
        if (src != null) out.push(["Source", thing(rt, src)]);
        out;
      case NButton(_, act): [
        ["Text", clip(Project.textOf(rt, n))],
        ["Press", does(rt, act)]
      ];
      case NInput(cell, hint): [
        ["Target", thing(rt, cell)],
        ["Hint", clip(hint)]
      ];
    }
  }

  // The whole app, when nothing is selected — the panel is never blank.
  public static function app(rt: Rt): Array<Array<String>> {
    var out = [["Parts", Std.string(Project.order(rt.app).length)]];
    var ids = [for (c in rt.cellTy.keys()) c];
    ids.sort(function(a, b) return Reflect.compare((a : String), (b : String)));
    for (id in ids) {
      var v = Eval.cellVal(rt, id);
      out.push([thing(rt, id), v == null ? "—" : show(v)]);
    }
    return out;
  }

  static function does(rt: Rt, a: ActionData): String {
    return switch a {
      case AIncr(c): thing(rt, c) + " + 1";
      case AToggle(c): "Flip " + thing(rt, c).toLowerCase();
      case ASet(c, v): thing(rt, c) + " = " + show(v);
    }
  }

  // A value by its type, never by its identifier.
  public static function thing(rt: Rt, c: CellId): String {
    var ty = rt.cellTy.get(c);
    if (ty == null) return "Value";
    return switch ty {
      case TInt: "Number";
      case TStr: "Text";
      case TBool: "Switch";
    }
  }

  public static function show(v: Val): String {
    return switch v {
      case VInt(i): Std.string(i);
      case VStr(s): clip(s);
      case VBool(b): b ? "On" : "Off";
    }
  }

  static function clip(s: String): String {
    return s.length <= MAX ? s : s.substr(0, MAX - 1) + "…";
  }

  static function feeds(rt: Rt, id: NodeId, s: Slot): Null<CellId> {
    for (e in rt.app.edges)
      if ((e.dst : String) == (id : String) && e.slot == s) return e.src;
    return null;
  }
}
