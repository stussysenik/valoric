package kernel.emit;

import kernel.emit.Target.Built;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The one walk over a document, parameterised by the target it renders into.
// Nothing here names a target: the only way out is the interface, so adding a
// stack adds a file and a registry line and changes no line of this walk.
//
// Every match is exhaustive with no default branch. A NodeKind or ActionData
// constructor added to the grammar breaks this file at compile time, which is
// the difference between a compiler and a generator — a case cannot go missing
// on the way to a user.
//
// Expressions render here rather than on the interface: every registered target
// is a JS framework, so they agree on operator syntax and differ only at three
// seats — a literal, a cell read, and a repeater field — which the target owns.
// A non-JS target
// (Flutter, excluded from this change) makes this composition a per-target
// concern, and the day it is proposed the seam moves onto the interface.
class Emit {
  // The emitted unit: state from the cell list, derived values in dependency
  // order, one handler per button, and the root node rendered into the body.
  public static function app(a: App, t: Target): String {
    var states: Array<String> = [];
    for (c in a.cells) if (c.from == null) states.push(t.state(c.id, c.ty, c.init));

    var derives: Array<String> = [];
    for (c in derivedOrder(a.cells)) derives.push(t.derive(c.id, c.ty, expr(c.from, t)));

    var tys = new Map<String, Ty>();
    for (c in a.cells) tys.set(c.id, c.ty);

    var bound = slots(a.edges, t);
    var handlers: Array<String> = [];
    var body = node(a.root.k, a.root.id, a.root.style, bound, handlers, tys, false, t);
    return t.file(states, derives, handlers, body);
  }

  // Derived cells in an order where a value is declared before it is read. The
  // evaluator holds the same order in Rt.derivedOrder, seeded from a Map's
  // keys; emission cannot borrow it, because a Map states no iteration order
  // and the output must be byte-identical across processes and targets. The
  // pass below is stable by construction: it scans the cell list in document
  // order and takes whatever is ready, so equal documents emit equal files.
  // A cycle is refused by gate 2, so the remainder can only be empty.
  static function derivedOrder(cells: Array<Cell>): Array<Cell> {
    var derived = new Map<String, Bool>();
    for (c in cells) if (c.from != null) derived.set(c.id, true);
    var left = cells.filter(function(c) return c.from != null);
    var done = new Map<String, Bool>();
    var order: Array<Cell> = [];
    while (left.length > 0) {
      var wait: Array<Cell> = [];
      for (c in left) {
        if (ready(c, derived, done)) { order.push(c); done.set(c.id, true); }
        else wait.push(c);
      }
      if (wait.length == left.length) throw "gate 2 admitted a cycle between derived cells";
      left = wait;
    }
    return order;
  }

  // Ready when every derived cell it reads is already declared. A read of a
  // state cell is always ready: state is declared before any derived value.
  static function ready(c: Cell, derived: Map<String, Bool>, done: Map<String, Bool>): Bool {
    for (id in reads(c.from)) if (derived.exists(id) && !done.exists(id)) return false;
    return true;
  }

  static function reads(x: Expr): Array<CellId> {
    return switch x {
      case XLit(_) | XField(_): [];
      case XCell(c): [c];
      case XBin(_, l, r): reads(l).concat(reads(r));
      case XFn(_, of): reads(of);
    }
  }

  // An edge is a live read: the node's slot shows what the λ makes of its
  // source, recomputed when the source changes. One entry per destination slot,
  // keyed the way Eval keys its seats.
  static function slots(edges: Array<EdgeData>, t: Target): Map<String, String> {
    var m = new Map<String, String>();
    for (e in edges) {
      var src = switch e.src {
        case SCell(id): t.read(id);
        case SField(name): t.field(name);
      };
      m.set(seat(e.dst, e.slot), lam(e.fn, src));
    }
    return m;
  }

  static inline function seat(id: NodeId, s: Slot): String {
    return '$id/' + (s == SText ? "text" : "label");
  }

  // `row` carries the one fact a target cannot see: whether this node sits
  // inside a repeater, and so whether a press here has a row to read. It is set
  // once, where the repeater is, and inherited by everything below it.
  static function node(k: NodeKind, id: NodeId, st: Style, bound: Map<String, String>,
                       handlers: Array<String>, tys: Map<String, Ty>, row: Bool,
                       t: Target): String {
    return switch k {
      case NText(content):
        t.text(content, bound.get(seat(id, SText)), st);
      case NStack(dir, gap, kids):
        t.stack(dir, gap, walk(kids, bound, handlers, tys, row, t), st);
      case NGrid(cols, gap, kids):
        t.grid(cols, gap, walk(kids, bound, handlers, tys, row, t), st);
      case NEach(src, kids):
        t.each(t.read(src), walk(kids, bound, handlers, tys, true, t), st);
      case NScreen(at, kids):
        t.screen(at, [
          for (kid in ordered(kids))
            {name: (kid.id : String),
             body: node(kid.k, kid.id, kid.style, bound, handlers, tys, row, t)}
        ], st);
      case NImg(src, alt):
        t.img(src, alt, st);
      case NInput(cell, placeholder):
        t.input(cell, placeholder, st);
      case NButton(label, act):
        var on = handlerName(id);
        handlers.push(t.handler(on, action(act, tys, t), row));
        t.button(label, bound.get(seat(id, SLabel)), on, row, st);
    }
  }

  // Children in document order: pos is a fractional index, so the string sort
  // is the order the author sees. Site.ordered is the same read.
  static function walk(kids: Array<ChildEntry>, bound: Map<String, String>,
                       handlers: Array<String>, tys: Map<String, Ty>, row: Bool,
                       t: Target): Array<String> {
    return [for (kid in ordered(kids)) node(kid.k, kid.id, kid.style, bound, handlers, tys, row, t)];
  }

  static function ordered(kids: Array<ChildEntry>): Array<ChildEntry> {
    var sorted = kids.copy();
    sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
    return sorted;
  }

  // A node id is unique in the document and its charset is [a-z0-9-], so one
  // substitution makes an identifier no two nodes can share.
  static function handlerName(id: NodeId): String {
    return "on_" + StringTools.replace(id, "-", "_");
  }

  static function action(a: ActionData, tys: Map<String, Ty>, t: Target): String {
    return switch a {
      case ASet(cell, to): t.set(cell, to);
      case AToggle(p): t.toggle(p);
      case AIncr(cell): t.incr(cell);
      case AAppend(list, seq, fields): t.append(list, seq, row(list, seq, fields, tys, t),
                                                resets(fields, tys, t));
      case ADrop(list, key): t.drop(list, expr(key, t));
      case APatch(p, to): t.patch(p, to);
      case AMove(from, to, key, before): t.move(from, to, key, before);
    }
  }

  // The appended record, whole, in the element type's field order. Eval builds
  // the same record from Ir.zero and overwrites the named fields; the field
  // order is the type's, so equal documents emit equal rows. The key is the
  // kernel's — "i" and the counter, spelled as the expression it is, so the
  // target's own literal and read seats write it.
  static function row(list: CellId, seq: CellId, fields: Array<AField>,
                      tys: Map<String, Ty>, t: Target): Array<Built> {
    var elem = switch tys.get(list) {
      case TList(of): of;
      case ty: throw 'gate 2 admitted append on ${Ir.tyName(ty)}';
    };
    var decl = switch elem {
      case TRec(fs): fs;
      case ty: throw 'gate 2 admitted append building ${Ir.tyName(ty)}';
    };
    var named = new Map<String, String>();
    for (f in fields) named.set(f.name, expr(f.from, t));
    var key = expr(XBin(BAdd, XLit(VStr("i")), XFn(FShowInt, XCell(seq))), t);
    return [for (f in decl) {
      name: f.name,
      from: f.name == "key" ? key
            : named.exists(f.name) ? named.get(f.name)
            : t.lit(Ir.zero(f.ty))
    }];
  }

  // Append consumes what it read: a cell operand returns to its type's zero on
  // the same press, so the field it was typed into is emptied. Eval's own line.
  static function resets(fields: Array<AField>, tys: Map<String, Ty>, t: Target): Array<Built> {
    var out: Array<Built> = [];
    for (f in fields) switch f.from {
      case XCell(c): out.push({name: c, from: t.lit(Ir.zero(tys.get(c)))});
      case XLit(_) | XField(_) | XBin(_, _, _) | XFn(_, _):
    }
    return out;
  }

  static function expr(x: Expr, t: Target): String {
    return switch x {
      case XLit(v): t.lit(v);
      case XCell(c): t.read(c);
      case XField(name): t.field(name);
      case XBin(op, l, r): bin(op, expr(l, t), expr(r, t), divisor(r));
      case XFn(f, of): lam(f, expr(of, t));
    }
  }

  // Int arithmetic, matching Ir.bin: division truncates toward zero and a zero
  // divisor answers 0 rather than the host's Infinity. The guard is emitted at
  // the operator, not in a prelude, so the unit stands alone — and it collapses
  // where the document wrote the divisor, which is where most documents write
  // it. The divisor is spelled twice in the general case, which is free: an
  // Expr is a literal, a read, an operator, or a λ over one, so it is pure.
  //
  // What does not survive: Ir.clamp saturates at the int bounds and JS carries
  // doubles, so a sum past 2^31 differs. Closing it costs a wrapper on every
  // operator; it is a named divergence, not an oversight (NOTES, task 3).
  static function bin(op: Bin, l: String, r: String, rLit: Null<Int>): String {
    return switch op {
      case BAdd: '($l + $r)';
      case BSub: '($l - $r)';
      case BMul: '($l * $r)';
      case BDiv | BMod if (rLit == 0): "0";
      case BDiv if (rLit != null): 'Math.trunc($l / $r)';
      case BMod if (rLit != null): '($l % $r)';
      case BDiv: '($r === 0 ? 0 : Math.trunc($l / $r))';
      case BMod: '($r === 0 ? 0 : $l % $r)';
    }
  }

  // The divisor's value where the document wrote one, so the guard folds.
  static function divisor(r: Expr): Null<Int> {
    return switch r {
      case XLit(VInt(i)): i;
      case XLit(_) | XCell(_) | XField(_) | XBin(_, _, _) | XFn(_, _): null;
    }
  }

  // A λ over one rendered operand. The scalar λs are Ir.apply projected into
  // JS; read-int is written out rather than delegated to parseInt, whose
  // accepted forms are wider than the kernel's — one optional sign, digits,
  // nothing else, every other string zero.
  //
  // The collection λs carry payloads, have no wire spelling, and gate 2 refuses
  // every edge that could reach one, so no parsed document holds one. Rendering
  // them would be output no test can produce. The throw is Ir.apply's own line,
  // one layer out.
  static function lam(f: Fn, of: String): String {
    return switch f {
      case FIdStr: of;
      case FUpper: '$of.toUpperCase()';
      case FShowInt | FShowBool: 'String($of)';
      case FReadInt: '(/^-?[0-9]+$/.test($of) ? parseInt($of, 10) : 0)';
      case FCount | FProject(_) | FSort(_, _) | FFilter(_):
        throw 'gate 2 admitted ${Ir.fnName(f)} into an emitted expression';
    }
  }
}
