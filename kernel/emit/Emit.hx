package kernel.emit;

import kernel.emit.Target.Built;
import kernel.emit.Target.Kid;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The one walk over a document, parameterised by the target it renders into and
// the skin it writes declarations through. Nothing here names either: the only
// way out is the two interfaces, so adding a stack — or a fourth place for a
// declaration to live — adds a file and a registry line and changes no line of
// this walk.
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
  public static function app(a: App, t: Target, k: Skin): String {
    t.skin(k);
    var states: Array<String> = [];
    for (c in a.cells) if (c.from == null) states.push(t.state(c.id, c.ty, c.init));

    var derives: Array<String> = [];
    for (c in derivedOrder(a.cells)) derives.push(t.derive(c.id, c.ty, expr(c.from, t)));

    var tys = new Map<String, Ty>();
    for (c in a.cells) tys.set(c.id, c.ty);

    var bound = slots(a.edges, t);
    var handlers: Array<String> = [];
    var body = node(a.root.k, a.root.id, a.root.style, a.root.role, bound, handlers, tys, false, t);
    return t.file(states, derives, handlers, body);
  }

  // The whole project: the frame's tree, the skin's stylesheets, and the host's
  // own units, composed in that order. The three registries meet here and
  // nowhere else — this is the one line that says a project is a frame times a
  // skin times a ship, and it holds no name from any of the three.
  public static function project(a: App, t: Target, k: Skin, s: Ship): Array<Unit> {
    return s.project(t, t.tree(app(a, t, k)).concat(k.units()));
  }

  // One node's emitted fragment: the bytes the file holds for that node and
  // its subtree, rendered by the same walk the file came from. The code pane
  // is a rendering of the selection, so the fragment has to be the file's own
  // bytes for that node — never a second walk with different rules.
  // `row` is true when the node stands inside a repeater, exactly as the
  // file's walk would have set it. An id the tree does not hold throws, the
  // way gate 2 refuses a document the walk cannot reach: a selection the
  // tree never had is a defect, not a rendering.
  public static function fragment(a: App, t: Target, k: Skin, id: NodeId): String {
    t.skin(k);
    var tys = new Map<String, Ty>();
    for (c in a.cells) tys.set(c.id, c.ty);
    var bound = slots(a.edges, t);
    var handlers: Array<String> = [];
    var seat = find(a.root, id, false);
    if (seat == null) throw 'the document holds no node "$id"';
    return node(seat.k, seat.id, seat.style, seat.role, bound, handlers, tys, seat.row, t);
  }

  // The node's kind, style and role, plus whether it sits inside a repeater.
  // The walk sets `row` once, where the each stands, and inherits it below;
  // this descent is the same inheritance, so the fragment and the file agree
  // on the flag a press reads.
  static function find(n: Node, id: NodeId, row: Bool): Null<{k: NodeKind, id: NodeId,
      style: Style, role: Role, row: Bool}> {
    if ((n.id : String) == (id : String))
      return {k: n.k, id: n.id, style: n.style, role: n.role, row: row};
    return switch n.k {
      case NText(_) | NImg(_, _) | NInput(_, _) | NCheckout(_, _): null;
      case NStack(_, _, ks) | NGrid(_, _, ks) | NEach(_, ks) | NScreen(_, ks):
        var deeper = row || n.k.match(NEach(_, _));
        for (kid in ks) {
          var hit = find({k: kid.k, id: kid.id, style: kid.style, role: kid.role},
                         id, deeper);
          if (hit != null) return hit;
        }
        null;
      case NButton(_, _): null;
    }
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

  // Ir.exprCells, which is the same read: a predicate is the one λ payload that
  // is itself an expression, so the value it names is a dependency of the cell
  // holding the filter. Missing it emits a use above its declaration.
  static function reads(x: Expr): Array<CellId> {
    return switch x {
      case XLit(_) | XField(_): [];
      case XCell(c): [c];
      case XBin(_, l, r): reads(l).concat(reads(r));
      case XFn(FFilter(p), of): reads(of).concat(reads(p.to));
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
  //
  // `role` travels beside `st` because both are parameters of the node rather
  // than facts about its kind, and both reach the target untouched: the walk
  // holds no element name, which is what keeps a sixth frame from editing this
  // file to say what a heading is.
  static function node(k: NodeKind, id: NodeId, st: Style, role: Role,
                       bound: Map<String, String>,
                       handlers: Array<String>, tys: Map<String, Ty>, row: Bool,
                       t: Target): String {
    return switch k {
      case NText(content):
        t.text(id, content, bound.get(seat(id, SText)), st, role);
      case NStack(dir, gap, kids):
        t.stack(id, dir, gap, walk(kids, bound, handlers, tys, row, t), st, role);
      case NGrid(cols, gap, kids):
        t.grid(id, cols, gap, walk(kids, bound, handlers, tys, row, t), st, role);
      case NEach(src, kids):
        t.each(id, t.read(src), walk(kids, bound, handlers, tys, true, t), st, role);
      case NScreen(at, kids):
        t.screen(id, at, [
          for (kid in ordered(kids))
            {name: (kid.id : String),
             body: node(kid.k, kid.id, kid.style, kid.role, bound, handlers, tys, row, t)}
        ], st);
      case NImg(src, alt):
        t.img(id, src, alt, st, role);
      case NInput(cell, placeholder):
        t.input(id, cell, placeholder, st, role);
      case NButton(label, act):
        var on = handlerName(id);
        handlers.push(t.handler(on, action(act, tys, t), row));
        t.button(id, label, bound.get(seat(id, SLabel)), on, row, st, role);
      case NCheckout(label, list):
        t.checkout(id, label, list, bound.get(seat(id, SLabel)), st, role);
    }
  }

  // Children in document order: pos is a fractional index, so the string sort
  // is the order the author sees. Site.ordered is the same read.
  static function walk(kids: Array<ChildEntry>, bound: Map<String, String>,
                       handlers: Array<String>, tys: Map<String, Ty>, row: Bool,
                       t: Target): Array<Kid> {
    return [
      for (kid in ordered(kids))
        {role: kid.role,
         body: node(kid.k, kid.id, kid.style, kid.role, bound, handlers, tys, row, t)}
    ];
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
      // Ir.eval's own division: a filter is the one λ whose payload is an
      // expression, so it is rendered in the caller's environment rather than
      // handed to lam, which sees a single operand. Every other λ composes.
      case XFn(FFilter(p), of): keep(p, expr(of, t), expr(p.to, t));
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
  // count is wire-form (Ir.fns, readFn, the golem grammar) and Ir.apply computes
  // it, so a document can and does hold one: it renders as the source's length,
  // which is the item tally on every JS target because a list is an array in all
  // of them.
  //
  // The collection λs carry a payload and reach a derived cell from a built
  // document, so they render here too. A filter never arrives: its payload is an
  // expression, so expr() renders it one branch above, and the only path left to
  // this seat is an edge — where a list cannot stand, which is Ir.apply's own
  // refusal one layer out.
  static function lam(f: Fn, of: String): String {
    return switch f {
      case FIdStr: of;
      case FUpper: '$of.toUpperCase()';
      case FShowInt | FShowBool: 'String($of)';
      case FReadInt: '(/^-?[0-9]+$/.test($of) ? parseInt($of, 10) : 0)';
      case FCount: '$of.length';
      // One output per input, source order kept — Ir.apply's line. Ir reads an
      // absent field as the field type's zero; an emitted record carries every
      // declared field, because a row is written whole in the element type's
      // field order and a literal writes every key, so the access is total
      // without the type the walk does not carry here (NOTES, task 9).
      case FProject(field): '$of.map(function (_v) { return ${at("_v", field)}; })';
      case FSort(field, dir): order(of, field, dir);
      case FFilter(_):
        throw 'gate 2 admitted ${Ir.fnName(f)} into a slot';
    }
  }

  // A field of a record, addressed the way every JS target spells one: the name
  // is a document string, so it is written as a subscript rather than as a
  // member, and no identifier rule enters. haxe.Json.stringify is the escape
  // the targets already use, and JSON string syntax is a subset of JS.
  static inline function at(v: String, field: String): String {
    return v + "[" + haxe.Json.stringify(field) + "]";
  }

  // Ir.sortItems projected into JS, comparator included. The order must be a
  // function of the data and not of the host's Array.sort: the seats carry their
  // authored index, cmpVal's constructor rank orders values whose shapes differ,
  // and the index breaks every tie — so no two seats ever compare 0 and the
  // permutation is the same whichever algorithm the runtime is on.
  //
  // The rank is read off the JS value because the type is erased in the output:
  // absent 0, bool 1, int 2, str 3, list 4, record 5, which is Ir.valRank. A JS
  // string comparison is code-unit lexicographic with the shorter prefix first,
  // which is Canonical.compareUtf8's own loop.
  static function order(of: String, field: String, dir: Ord): String {
    var rank = 'function _k(_v) { return _v === undefined ? 0 : typeof _v === "boolean" ? 1'
      + ' : typeof _v === "number" ? 2 : typeof _v === "string" ? 3 : Array.isArray(_v) ? 4 : 5; }';
    var cmp = 'function _c(_x, _y) { var _a = _k(_x), _b = _k(_y);'
      + ' if (_a !== _b) return _a < _b ? -1 : 1;'
      + ' if (_a === 1) return _x === _y ? 0 : (_x ? 1 : -1);'
      + ' if (_a === 2 || _a === 3) return _x < _y ? -1 : (_x > _y ? 1 : 0);'
      + ' return 0; }';
    var by = 'function (_x, _y) { var _d = _c(' + at("_x[1]", field) + ', ' + at("_y[1]", field) + ');'
      + ' return _d === 0 ? _x[0] - _y[0] : ' + (dir == Up ? "_d" : "-_d") + '; }';
    return '(function (_l) { $rank $cmp'
      + ' return _l.map(function (_v, _i) { return [_i, _v]; }).sort($by)'
      + '.map(function (_s) { return _s[1]; }); })($of)';
  }

  // Ir.keepItems, with the predicate's operand evaluated once at the call and
  // an absent field never matching. Equality is Ir.eqVal: identity for a scalar,
  // structure for a composite — a record is an object in every JS target, and
  // `===` on two objects is reference identity, which would answer an empty
  // list for every composite field rather than refusing.
  static function keep(p: Pred, of: String, to: String): String {
    var eq = 'function _e(_x, _y) { if (_x === _y) return true;'
      + ' if (Array.isArray(_x)) { if (!Array.isArray(_y) || _x.length !== _y.length) return false;'
      + ' for (var _i = 0; _i < _x.length; _i++) if (!_e(_x[_i], _y[_i])) return false; return true; }'
      + ' if (_x !== null && typeof _x === "object") {'
      + ' if (_y === null || typeof _y !== "object" || Array.isArray(_y)) return false;'
      + ' var _n = Object.keys(_x); if (_n.length !== Object.keys(_y).length) return false;'
      + ' for (var _j = 0; _j < _n.length; _j++) if (!_e(_x[_n[_j]], _y[_n[_j]])) return false;'
      + ' return true; } return false; }';
    var got = at("_v", p.field);
    return '(function (_l, _t) { $eq'
      + ' return _l.filter(function (_v) { return $got !== undefined && _e($got, _t); });'
      + ' })($of, $to)';
  }
}
