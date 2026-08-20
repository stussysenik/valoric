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

// One motion-carrying part: the thing the Timeline draws a row for and the
// inspector shows a motion row on. It holds no motion of its own — it is a
// reading of the edges, made once so two surfaces cannot answer differently.
@:structInit class Track {
  public var id: NodeId;
  public var name: String;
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
      m: Measure, wireframe: Bool = false): {frame: Frame, hits: Array<Hit>} {
    var pad = Tok.space(Sections);
    var inner = Tok.space(GroupPad);
    var root = lay(rt, rt.app.root, pad + inner, pad + inner, m);

    var cmds: Array<DrawCmd> = [];
    cmds.push(DRect(0, 0, vw, vh, CDesk, null, RNone));
    dots(cmds, vw, vh);
    cmds.push(DRect(pad, pad, root.w + inner * 2, root.h + inner * 2,
      CRaised, CHair, RL));
    paint(rt, cmds, root, sel, wireframe);

    var hits: Array<Hit> = [];
    collect(root, hits);
    return {frame: {w: vw, h: vh, cmds: cmds}, hits: hits};
  }

  public static function overlay(rt: Rt, hits: Array<Hit>, sel: Null<NodeId>, drag: Null<{id: String, px: Int, py: Int}>, land: Null<Hit>, vw: Int, vh: Int, m: Measure, ?hover: Null<NodeId>): Frame {
    var cmds: Array<DrawCmd> = [];
    if (hover != null && hover != sel) {
      for (h in hits) {
        if ((h.id : String) == (hover : String)) {
          var o = Tok.space(Micro);
          cmds.push(DRect(h.x - o, h.y - o, h.w + o * 2, h.h + o * 2, null, CGrammarSoft, RS));
          break;
        }
      }
    }
    if (sel != null) {
      for (h in hits) {
        if ((h.id : String) == (sel : String)) {
          var o = Tok.space(Micro);
          cmds.push(DRect(h.x - o, h.y - o, h.w + o * 2, h.h + o * 2, CGrammarSoft, CRing, RS));
          
          var hw = 8;
          var hw2 = 4;
          var hx = [h.x - o, h.x + Std.int(h.w/2), h.x + h.w + o];
          var hy = [h.y - o, h.y + Std.int(h.h/2), h.y + h.h + o];
          for (i in 0...3) {
            for (j in 0...3) {
              if (i == 1 && j == 1) continue;
              cmds.push(DRect(Std.int(hx[i]) - hw2, Std.int(hy[j]) - hw2, hw, hw, CDesk, CGrammar, RNone));
            }
          }
          break;
        }
      }
    }
    if (drag != null) {
      var n = null;
      var all = order(rt.app);
      for (x in all) if ((x.id : String) == drag.id) { n = x; break; }
      if (n != null) {
        cmds.push(DAlpha(true));
        var l = lay(rt, n, drag.px, drag.py, m);
        paint(rt, cmds, l, null, false);
        cmds.push(DAlpha(false));
      }
    }
    // Over the ghost, never under it: the bar is the outcome and the ghost is
    // only what the hand is holding.
    if (land != null) {
      cmds.push(DRect(land.x, land.y, land.w, land.h, CGrammar, null, RNone));
    }
    return {w: vw, h: vh, cmds: cmds};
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
        case NButton(_, ASet(c, _)) | NButton(_, AIncr(c)): c;
        case NButton(_, AToggle(p)): p.root;
        case NInput(c, _): c;
        case _: null;
      }
      if (writes != null) {
        var i = held(writes);
        if (i >= 0) wires.push({v: i, p: seat(n), into: false});
      }
      for (e in rt.app.edges) {
        if ((e.dst : String) != (n.id : String)) continue;
        switch e.src {
          case SCell(id):
            var i = held(id);
            if (i >= 0) wires.push({v: i, p: seat(n), into: true});
          case SField(_):
        }
      }
    }
    return {vals: vals, parts: parts, wires: wires};
  }

  // The logic page's scene, on the same lattice as the artboard: values in the
  // near column, the parts that touch them in the far one, one wire between
  // each pair. A document that carries nothing draws the lattice alone — the
  // region's structure with zero rows, which is the empty state.
  // Returns the same pair the artboard returns: the drawn frame and the rects
  // a pointer resolves against. Only the far column stands in the hit list —
  // a part is a node and carries an id, a value is a cell and carries none, so
  // there is nothing for a selection to become on the near column.
  public static function graph(rt: Rt, sel: Null<NodeId>, vw: Int, vh: Int,
      m: Measure): {frame: Frame, hits: Array<Hit>} {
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
      var x1 = vx + vwid;
      var x2 = px;
      // Cubic bezier for a smooth S-curve between nodes.
      var cxOffset = Std.int((x2 - x1) * 0.4);
      cmds.push(DCubic(x1, y1, x1 + cxOffset, y1, x2 - cxOffset, y2, x2, y2, CHair));
      // the end that receives carries the mark, so direction is read from the
      // geometry rather than from a second colour
      var d = Tok.space(Micro) * 2;
      var ex = w.into ? x2 : x1;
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
    var hits: Array<Hit> = [];
    for (j in 0...f.parts.length) {
      var y = pad + j * pitch;
      cmds.push(DRect(px, y, pwid, rh, CRaised, CHair, RS));
      cmds.push(DText(px + gap, base(y + Tok.space(Within), TrLabel),
        Say.kind(f.parts[j]), TrLabel, CText));
      hits.push({id: f.parts[j].id, x: px, y: y, w: pwid, h: rh});
    }

    // The mark is the selection's third rendering, drawn the way the artboard
    // draws it — one value, three surfaces, never three copies.
    if (sel != null)
      for (h in hits)
        if ((h.id : String) == (sel : String)) {
          var o = Tok.space(Micro);
          cmds.push(DRect(h.x - o, h.y - o, h.w + o * 2, h.h + o * 2,
            CGrammarSoft, CRing, RS));
          break;
        }
    return {frame: {w: vw, h: vh, cmds: cmds}, hits: hits};
  }

  // --- motion ---------------------------------------------------------------

  // Motion is not a property a part carries: a part moves iff an edge sources
  // one of its slots from the clock cell. One hop over the edges the document
  // already holds, read at render time — so removing the edge removes the
  // motion, with no flag and no second list to keep in step.
  public static function moves(rt: Rt, id: NodeId): Bool {
    var c = rt.app.clock;
    if (c == null) return false;
    for (e in rt.app.edges) {
      if ((e.dst : String) != (id : String)) continue;
      switch e.src {
        case SCell(src): if ((src : String) == (c : String)) return true;
        case SField(_):
      }
    }
    return false;
  }

  // The Timeline's rows, in document order. The row is the part, not the
  // binding, so a part the clock feeds twice stands once.
  public static function tracks(rt: Rt): Array<Track> {
    var out: Array<Track> = [];
    for (n in order(rt.app)) if (moves(rt, n.id)) out.push({id: n.id, name: Say.kind(n)});
    return out;
  }

  static final MARKS = 5;

  // The ruler reads the clock: the leading mark is the cell's value now and
  // the rest follow it by the motion step, so the numbers on screen are the
  // document's value and not a scale drawn beside it. A document naming no
  // clock keeps the marks and carries no value.
  public static function ruler(rt: Rt): Array<String> {
    var c = rt.app.clock;
    if (c == null) return [for (i in 0...MARKS) ""];
    var v = switch Eval.cellVal(rt, c) { case VInt(i): i; case _: 0; };
    var s = stepMs();
    return [for (i in 0...MARKS) '${v + i * s} ms'];
  }

  // The span the scrubbable ruler covers, in milliseconds: the latest keyframe
  // time of any anim in the document, or the motion step when there is none.
  // The ruler maps its full width to [0, span], so a drag to the quarter point
  // of a 0->2000 animation scrubs the clock to ~500. A document naming a clock
  // but no anim still scrubs a single step.
  public static function span(rt: Rt): Int {
    if (rt.app.clock == null) return stepMs();
    var max = 0;
    for (e in rt.app.edges) {
      var a = e.anim;
      if (a == null || a.keys.length == 0) continue;
      var t = a.keys[a.keys.length - 1].t;
      if (t > max) max = t;
    }
    return max > 0 ? max : stepMs();
  }

  // The step between marks, in the unit the ruler prints. Read off the token
  // file the face is built from, so the ruler's spacing is the same duration
  // the chrome animates in.
  static var ms: Int = -1;

  static function stepMs(): Int {
    if (ms < 0) {
      var tk: Dynamic = haxe.Json.parse(haxe.Resource.getString("tokens"));
      ms = Std.parseInt(Reflect.field(Reflect.field(tk, "motion"), "slow"));
    }
    return ms;
  }

  // --- geometry -----------------------------------------------------------

  // The x/y a parent's ChildEntry holds for `id` — the single source the
  // inspector X/Y rows read. Both coordinates live on the parent's entry, not
  // the node, and a child is absolute only when both are set; anything else
  // returns null and the rows stay hidden. Walks from the root because the
  // parent is found by reaching the entry that lists `id` among its kids.
  public static function pos(rt: Rt, id: NodeId): Null<{x: Int, y: Int}> {
    return search(rt.app.root, id);
  }
  static function search(n: Node, id: NodeId): Null<{x: Int, y: Int}> {
    return switch n.k {
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids):
        for (k in kids) {
          if (k.id == id && k.x != null && k.y != null) return {x: k.x, y: k.y};
          var r = search({id: k.id, k: k.k}, id);
          if (r != null) return r;
        }
        null;
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): null;
    }
  }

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
      case NCheckout(label, _):
        var live = Eval.slotVal(rt, n.id, SLabel);
        live != null ? live : label;
      case NInput(_, placeholder): placeholder;
      case NImg(_, alt): alt;
      case NStack(_, _, _): "";
      case NEach(_, _): "";
      case NGrid(_, _, _): "";
      case NScreen(_, _): "";
    }
  }

  static function lay(rt: Rt, n: Node, x: Int, y: Int, m: Measure, ?item: Val): Lay {
    return switch n.k {
      // A router lays out as the one screen that stands: the screens that do not
      // stand take no space, the way they take none in the served page.
      case NScreen(at, kids):
        var only = Eval.shownKid(rt, at, kids);
        lay(rt, {id: n.id, k: NStack(DV, Within, only == null ? [] : [only])}, x, y, m, item);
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
          var kn: Node = item == null ? {id: k.id, k: k.k} : nodeFor(rt, k, item);
          // Absolute placement: a child carrying x/y is pinned at the parent
          // origin plus its own offset and takes no part in flex flow — it does
          // not advance the cursor and does not grow the stack's track. Without
          // both coordinates the child lays out by pos as before.
          var abs = k.x != null && k.y != null;
          var l = lay(rt, kn, abs ? x + k.x : cx, abs ? y + k.y : cy, m, item);
          // Absolute size: a child carrying w/h is forced to that box regardless
          // of what its kind computed — without it an empty stack minted by a
          // draw is 0×0 and invisible. The laid box is what hit-testing and the
          // flex track read, so the override lands in both at once.
          if (k.w != null) l = {n: l.n, x: l.x, y: l.y, w: k.w, h: k.h != null ? k.h : l.h, kids: l.kids};
          laid.push(l);
          if (abs) continue;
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

      case NCheckout(_, _):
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

      case NEach(src, kids):
        var laid: Array<Lay> = [];
        var cx = x;
        var cy = y;
        var w = 0;
        var h = 0;
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        for (item in eachItems(rt, src)) {
          for (k in sorted) {
            var l = lay(rt, nodeFor(rt, k, item), cx, cy, m, item);
            laid.push(l);
            cy += l.h;
            h = cy - y;
            w = Std.int(Math.max(w, l.w));
          }
        }
        ({n: n, x: x, y: y, w: w, h: h, kids: laid} : Lay);

      case NGrid(cols, gap, kids):
        var g = Tok.space(gap);
        var cn = Ir.colsCount(cols);
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        // Two passes: the track width and the row height are the maxima of the
        // cells, so a column holds still when one cell's text grows (D68).
        var cw = 0;
        var rh = 0;
        var probe: Array<Lay> = [];
        for (k in sorted) {
          var kn: Node = item == null ? {id: k.id, k: k.k} : nodeFor(rt, k, item);
          var l = lay(rt, kn, x, y, m, item);
          probe.push(l);
          cw = Std.int(Math.max(cw, l.w));
          rh = Std.int(Math.max(rh, l.h));
        }
        var laid: Array<Lay> = [];
        for (i in 0...probe.length) {
          var kn = probe[i].n;
          laid.push(lay(rt, kn, x + (i % cn) * (cw + g), y + Std.int(i / cn) * (rh + g), m, item));
        }
        var rows = probe.length == 0 ? 0 : Std.int((probe.length - 1) / cn) + 1;
        var used = probe.length < cn ? probe.length : cn;
        ({
          n: n, x: x, y: y,
          w: used == 0 ? 0 : used * cw + (used - 1) * g,
          h: rows == 0 ? 0 : rows * rh + (rows - 1) * g,
          kids: laid
        } : Lay);

      // No raster reaches the stage: the workbench draws the image's box and
      // the description it carries, which is what the document actually holds.
      case NImg(_, _):
        var padx = Tok.space(GroupPad);
        var pady = Tok.space(Within);
        ({
          n: n, x: x, y: y,
          w: m(textOf(rt, n), TrBody) + padx * 2,
          h: Tok.line(TrBody) + pady * 2,
          kids: []
        } : Lay);
    }
  }

  static function keyOf(item: Val): String {
    return switch Ir.resolve(item, [PField("key")]) { case VStr(k): k; case _: "?"; };
  }

  static function eachItems(rt: Rt, src: CellId): Array<Val> {
    return switch Eval.cellVal(rt, src) { case VList(_, items): items; case _: []; }
  }

  static function fieldText(rt: Rt, id: NodeId, slot: Slot, item: Null<Val>): Null<String> {
    if (item == null) return null;
    for (e in rt.app.edges) {
      if ((e.dst : String) != (id : String) || e.slot != slot) continue;
      switch e.src {
        case SField(name):
          var v = Ir.resolve(item, [PField(name)]);
          return v == null ? null : fieldLam(e.fn, v);
        case SCell(_):
      }
    }
    return null;
  }

  static function fieldLam(f: Fn, v: Val): String {
    return switch [f, v] {
      case [FIdStr, VStr(s)]: s;
      case [FUpper, VStr(s)]: s.toUpperCase();
      case [FShowInt, VInt(i)]: Std.string(i);
      case [FShowBool, VBool(b)]: b ? "true" : "false";
      case _: "";
    }
  }

  static function itemText(rt: Rt, id: NodeId, slot: Slot, fallback: String, item: Null<Val>): String {
    var local = fieldText(rt, id, slot, item);
    if (local != null) return local;
    var live = Eval.slotVal(rt, id, slot);
    return live != null ? live : fallback;
  }

  static function nodeFor(rt: Rt, e: ChildEntry, item: Val): Node {
    var id: NodeId = Ir.scopeId(e.id, keyOf(item));
    var k = switch e.k {
      case NText(content): NText(itemText(rt, e.id, SText, content, item));
      case NButton(label, act): NButton(itemText(rt, e.id, SLabel, label, item), act);
      case NCheckout(label, list): NCheckout(itemText(rt, e.id, SLabel, label, item), list);
      case NStack(dir, gap, kids): NStack(dir, gap, kids);
      case NScreen(at, kids): NScreen(at, kids);
      case NInput(cell, placeholder): NInput(cell, placeholder);
      case NEach(src, kids): NEach(src, kids);
      case NImg(src, alt): NImg(src, alt);
      case NGrid(cols, gap, kids): NGrid(cols, gap, kids);
    };
    return {id: id, k: k};
  }

  // --- painting -----------------------------------------------------------

  // Each part renders as the real primitive it is — a button is a filled
  // rounded rect with a label, a field a bordered box, a drawn shape a frame —
  // not the labeled debug box every kind wore before. That uniform box was the
  // amateur look. Containers (a stack with children, a grid, a list, a screen)
  // are invisible and lay out their children; the selection ring is the only
  // time their bounds show — exactly as a frame behaves in the D15 tools.
  static function paint(rt: Rt, cmds: Array<DrawCmd>, l: Lay, sel: Null<NodeId>, wireframe: Bool): Void {
    switch l.n.k {
      case NStack(_, _, kids):
        if (kids.length == 0) {
          // An empty stack is a drawn shape/frame: a visible rectangle. This is
          // what the rect/ellipse/frame tools produce (the IR has no shape kinds
          // yet — an empty container IS the shape), so a drag on the canvas
          // yields a box you can see, not an invisible layout holder.
          if (wireframe)
            cmds.push(DRect(l.x, l.y, l.w, l.h, null, CHair, RM));
          else
            cmds.push(DRect(l.x, l.y, l.w, l.h, CRaised, CHair, RM));
        } else {
          // A layout container is invisible; its children are the surface.
          for (k in l.kids) paint(rt, cmds, k, sel, wireframe);
        }

      case NText(_):
        if (wireframe) {
          // Wireframe: a line representing text, with a "txt" mark.
          cmds.push(DRect(l.x, l.y, l.w, l.h, null, CHair, RM));
          cmds.push(DText(l.x + 2, l.y + l.h - 2, "txt", TrBody, CTextDim));
        } else {
          cmds.push(DText(l.x, base(l.y, TrBody), textOf(rt, l.n), TrBody, CText));
        }

      case NButton(_, _):
        if (wireframe) {
          // Wireframe: outline only, no fill.
          cmds.push(DRect(l.x, l.y, l.w, l.h, null, CHair, RM));
          cmds.push(DText(l.x + Tok.space(GroupPad),
            base(l.y + Tok.space(Within), TrLabel), textOf(rt, l.n), TrLabel, CTextDim));
        } else {
          // A real button: filled accent, white label. The accent's only job on
          // the surface is to mark what is actionable (the 10 in 60/30/10).
          cmds.push(DRect(l.x, l.y, l.w, l.h, CGrammar, null, RM));
          cmds.push(DText(l.x + Tok.space(GroupPad),
            base(l.y + Tok.space(Within), TrLabel), textOf(rt, l.n), TrLabel, CRaised));
        }

      case NInput(_, _):
        if (wireframe) {
          // Wireframe: outline only.
          cmds.push(DRect(l.x, l.y, l.w, l.h, null, CHair, RS));
          cmds.push(DText(l.x + Tok.space(GroupPad),
            base(l.y + Tok.space(Within), TrBody), textOf(rt, l.n), TrBody, CTextDim));
        } else {
          // A real field: white box, hairline border, dim placeholder.
          cmds.push(DRect(l.x, l.y, l.w, l.h, CRaised, CHair, RS));
          cmds.push(DText(l.x + Tok.space(GroupPad),
            base(l.y + Tok.space(Within), TrBody), textOf(rt, l.n), TrBody, CTextDim));
        }

      case NCheckout(_, _):
        // A checkbox: a bordered square with the label to its right.
        var s = Tok.line(TrLabel);   // square side == one label line tall
        var gap = Tok.space(Inline);
        if (wireframe) {
          cmds.push(DRect(l.x, l.y + Tok.space(Within), s, s, null, CHair, RS));
          cmds.push(DText(l.x + s + gap, base(l.y + Tok.space(Within), TrLabel),
            textOf(rt, l.n), TrLabel, CTextDim));
        } else {
          cmds.push(DRect(l.x, l.y + Tok.space(Within), s, s, CRaised, CHair, RS));
          cmds.push(DText(l.x + s + gap, base(l.y + Tok.space(Within), TrLabel),
            textOf(rt, l.n), TrLabel, CText));
        }

      case NImg(_, _):
        // An image placeholder: a framed box with the alt text. No raster
        // reaches the stage — the document holds the description, not pixels.
        if (wireframe) {
          cmds.push(DRect(l.x, l.y, l.w, l.h, null, CHair, RM));
          cmds.push(DText(l.x + Tok.space(GroupPad),
            base(l.y + Tok.space(Within), TrBody), "img", TrBody, CTextDim));
        } else {
          cmds.push(DRect(l.x, l.y, l.w, l.h, CRaised, CHair, RM));
          cmds.push(DText(l.x + Tok.space(GroupPad),
            base(l.y + Tok.space(Within), TrBody), textOf(rt, l.n), TrBody, CTextDim));
        }

      case NEach(_, _) | NGrid(_, _, _) | NScreen(_, _):
        // Containers: invisible, children are the surface.
        for (k in l.kids) paint(rt, cmds, k, sel, wireframe);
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

  // What the camera has to frame: every part's box unioned with the device
  // frame's own, in scene pixels. `Fit` is the only reason this exists, and it
  // is here rather than in `Shell` because a fit computed from the DOM would be
  // a second layout of a scene the projection already laid out.
  //
  // `null` is the empty extent, and it is a distinct value rather than a zero
  // box: a zero box at the origin is a real one-pixel scene at (0,0), and a
  // camera asked to frame it would zoom to 640% on nothing. An act with nothing
  // to do returns nothing, and the caller is inert.
  public static function extent(hits: Array<Hit>, fw: Int, fh: Int): Null<Hit> {
    var x0 = 0, y0 = 0, x1 = 0, y1 = 0, any = false;
    if (fw > 0 && fh > 0) { x1 = fw; y1 = fh; any = true; }
    for (h in hits) {
      if (h.w <= 0 || h.h <= 0) continue;
      if (!any) { x0 = h.x; y0 = h.y; x1 = h.x + h.w; y1 = h.y + h.h; any = true; continue; }
      if (h.x < x0) x0 = h.x;
      if (h.y < y0) y0 = h.y;
      if (h.x + h.w > x1) x1 = h.x + h.w;
      if (h.y + h.h > y1) y1 = h.y + h.h;
    }
    if (!any) return null;
    return {id: cast "", x: x0, y: y0, w: x1 - x0, h: y1 - y0};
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
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids): for (k in kids) walkEntry(k, out);
      case NText(_): {}
      case NButton(_, _): {}
      case NInput(_, _): {}
      case NImg(_, _): {}
      case NCheckout(_, _): {}
    }
  }

  static function walkEntry(e: ChildEntry, out: Array<Node>): Void {
    out.push({id: e.id, k: e.k});
    switch e.k {
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids): for (k in kids) walkEntry(k, out);
      case NText(_): {}
      case NButton(_, _): {}
      case NInput(_, _): {}
      case NImg(_, _): {}
      case NCheckout(_, _): {}
    }
  }

  public static function pressable(n: Node): Bool {
    return switch n.k {
      case NButton(_, _): true;
      case NCheckout(_, _): true;
      case NStack(_, _, _): false;
      case NText(_): false;
      case NInput(_, _): false;
      case NEach(_, _): false;
      case NImg(_, _): false;
      case NGrid(_, _, _): false;
      case NScreen(_, _): false;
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
      case NCheckout(_, _): "Checkout";
      case NInput(_, _): "Field";
      case NEach(_, _): "Each";
      case NImg(_, _): "Image";
      case NGrid(_, _, _): "Grid";
      case NScreen(_, _): "Screens";
    }
  }

  // What the part reads right now; a container reads its child count.
  public static function val(rt: Rt, n: Node): String {
    return switch n.k {
      case NStack(_, _, kids): Std.string(kids.length);
      case NEach(_, kids): Std.string(kids.length);
      case NGrid(_, _, kids): Std.string(kids.length);
      case NScreen(_, kids): Std.string(kids.length);
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): clip(Project.textOf(rt, n));
    }
  }

  // Inspector contents: the rows the kind owns, then the style algebra read
  // straight off `Scale.props`. The style half is never listed here — an axis
  // added to the algebra appears in the panel with no edit to this file,
  // which is the whole reason the vocabulary is data.
  public static function rows(rt: Rt, n: Node): Array<{name: String, val: String, kind: String, ?opts: Array<String>}> {
    var out = kindRows(rt, n);
    // The motion row is the Timeline row seen from the other surface: the same
    // one-hop edge read, reading the same value the ruler leads with. Named
    // `Clock` because `Motion` is already the style algebra's duration axis
    // below, and one word may name one concept (D53).
    if (Project.moves(rt, n.id))
      out.push({name: "Clock", val: Project.ruler(rt)[0], kind: "readonly"});
    // Absolute placement: a parent's ChildEntry carrying both x/y pins the
    // child, so the inspector offers X/Y rows that read the held value and
    // commit on change — quantising through Snap on the way in, never refusing.
    var at = Project.pos(rt, n.id);
    if (at != null) {
      out.push({name: "X", val: Std.string(at.x), kind: "string"});
      out.push({name: "Y", val: Std.string(at.y), kind: "string"});
    }
    for (p in kernel.scale.Scale.props)
      out.push({name: p.name, val: p.get(n.style), kind: "enum", opts: p.opts});
    return out;
  }

  static function kindRows(rt: Rt, n: Node): Array<{name: String, val: String, kind: String, ?opts: Array<String>}> {
    return switch n.k {
      case NStack(dir, gap, kids): [
        {name: "Axis", val: dir == DV ? "Vertical" : "Horizontal", kind: "enum", opts: ["Vertical", "Horizontal"]},
        {name: "Gap", val: kernel.ir.Ir.rankName(gap), kind: "enum",
         opts: [for (r in kernel.ir.Ir.ranks) kernel.ir.Ir.rankName(r)]},
        {name: "Items", val: Std.string(kids.length), kind: "readonly"}
      ];
      // A text an edge writes is not the node's to be told: the pulse would
      // put the cell's value back over anything typed here, so the row reads
      // what the part shows and offers no field. Otherwise the row IS the
      // authored string — whole, never clipped, since the field commits what
      // it holds and a clipped value would commit the ellipsis.
      case NText(content):
        var src = feeds(rt, n.id, SText);
        var out: Array<{name: String, val: String, kind: String, ?opts: Array<String>}> = [
          src == null
            ? {name: "Text", val: content, kind: "string"}
            : {name: "Text", val: clip(Project.textOf(rt, n)), kind: "readonly"}
        ];
        if (src != null) out.push({name: "Source", val: thing(rt, src), kind: "readonly"});
        out;
      case NButton(label, act):
        var src = feeds(rt, n.id, SLabel);
        var out: Array<{name: String, val: String, kind: String, ?opts: Array<String>}> = [
          src == null
            ? {name: "Text", val: label, kind: "string"}
            : {name: "Text", val: clip(Project.textOf(rt, n)), kind: "readonly"},
          {name: "Press", val: does(rt, act), kind: "readonly"}
        ];
        out;
      case NCheckout(label, list):
        var src = feeds(rt, n.id, SLabel);
        var out: Array<{name: String, val: String, kind: String, ?opts: Array<String>}> = [
          src == null
            ? {name: "Text", val: label, kind: "string"}
            : {name: "Text", val: clip(Project.textOf(rt, n)), kind: "readonly"},
          {name: "Source", val: thing(rt, list), kind: "readonly"}
        ];
        out;
      case NInput(cell, hint): [
        {name: "Target", val: thing(rt, cell), kind: "readonly"},
        {name: "Hint", val: hint, kind: "string"}
      ];
      case NEach(src, kids): [
        {name: "Source", val: thing(rt, src), kind: "readonly"},
        {name: "Items", val: Std.string(kids.length), kind: "readonly"}
      ];
      case NScreen(at, kids): [
        {name: "Target", val: thing(rt, at), kind: "readonly"},
        {name: "Screens", val: Std.string(kids.length), kind: "readonly"}
      ];
      case NImg(src, alt): [
        {name: "Source", val: src, kind: "string"},
        {name: "Alt", val: alt, kind: "string"}
      ];
      case NGrid(cols, gap, kids): [
        {name: "Columns", val: kernel.ir.Ir.colsName(cols), kind: "enum",
         opts: [for (c in kernel.ir.Ir.cols) kernel.ir.Ir.colsName(c)]},
        {name: "Gap", val: kernel.ir.Ir.rankName(gap), kind: "enum",
         opts: [for (r in kernel.ir.Ir.ranks) kernel.ir.Ir.rankName(r)]},
        {name: "Items", val: Std.string(kids.length), kind: "readonly"}
      ];
    }
  }

  // The whole app, when nothing is selected — the panel is never blank.
  public static function app(rt: Rt): Array<{name: String, val: String, kind: String, ?opts: Array<String>}> {
    var out: Array<{name: String, val: String, kind: String, ?opts: Array<String>}> = [
      {name: "Parts", val: Std.string(Project.order(rt.app).length), kind: "readonly"}
    ];
    var ids = [for (c in rt.cellTy.keys()) c];
    ids.sort(function(a, b) return Reflect.compare((a : String), (b : String)));
    for (id in ids) {
      var v = Eval.cellVal(rt, id);
      out.push({name: thing(rt, id), val: v == null ? "—" : show(v), kind: "readonly"});
    }
    return out;
  }

  static function does(rt: Rt, a: ActionData): String {
    return switch a {
      case AIncr(c): thing(rt, c) + " + 1";
      case AToggle(p): "Flip " + thing(rt, p.root).toLowerCase();
      case ASet(c, v): thing(rt, c) + " = " + show(v);
      case AAppend(_, _, _): "Append";
      case ADrop(_, _): "Drop";
      case APatch(_, _): "Patch";
      case AMove(_, _, _, _): "Move";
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
      case TList(_): "List";
      case TRec(_): "Record";
    }
  }

  public static function show(v: Val): String {
    return switch v {
      case VInt(i): Std.string(i);
      case VStr(s): clip(s);
      case VBool(b): b ? "On" : "Off";
      // Composites read as a count, never as their contents.
      case VList(_, items): count(items.length, "item");
      case VRec(fields): count(Lambda.count(fields), "field");
    }
  }

  static function count(n: Int, noun: String): String {
    return n + " " + noun + (n == 1 ? "" : "s");
  }

  static function clip(s: String): String {
    return s.length <= MAX ? s : s.substr(0, MAX - 1) + "…";
  }

  static function feeds(rt: Rt, id: NodeId, s: Slot): Null<CellId> {
    for (e in rt.app.edges)
      if ((e.dst : String) == (id : String) && e.slot == s) switch e.src {
        case SCell(id): return id;
        case SField(_):
      }
    return null;
  }
}
