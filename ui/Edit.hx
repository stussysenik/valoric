package;

import kernel.ir.Ir;
import kernel.eval.*;
import kernel.eval.Eval.Rt;
import kernel.canonical.*;
import kernel.ops.Ops;
import kernel.ops.Ops.PatchVerb;
import Selection;

// Edit — writes property changes as ledger ops.
//
// The inspector calls Edit.prop when a person changes a field. Edit
// derives the op that would change that one property, and Cohesion.dispatch
// commits it. The property is the grain — one edit, one op, one event.
//
// Every function here is pure: it takes the current state and returns
// the op to apply. It never mutates the ledger. The dispatch layer owns
// the commit. This is the same seam the kernel's Ops module keeps —
// Ops derives the mutation, Ledger commits it, Eval folds it.

class Edit {
  // Derive the op to set one property on the selected node.
  // Returns null if the property is not editable or the value is
  // outside its domain.
  public static function prop(rt: Rt, sel: Selection, name: String, value: String): Null<kernel.ops.Ops.Op> {
    switch sel {
      case SNone: return null;
      case SNode(id):
        var n = nodeAt(rt, id);
        var path = rt.paths.get(id);
        if (n == null || path == null) return null;
        return switch name {
          case 'text': setText(n, path, value);
          case 'label': setLabel(n, path, value);
          case 'placeholder': setPlaceholder(n, path, value);
          case 'src': setSrc(n, path, value);
          case 'alt': setAlt(n, path, value);
          case 'dir': setDir(n, path, value);
          case 'gap': setGap(n, path, value);
          case 'cols': setCols(n, path, value);
          case 'role': setRole(n, path, value);
          case _: null;
        }
    }
  }

  // Each edit function returns an op whose Set patch, committed and
  // folded, results in the named property having the named value. The
  // op's inverse carries the old value, so the ledger can rewind it.

  static function setText(n: Node, path: String, value: String): Null<kernel.ops.Ops.Op> {
    return switch n.k {
      case NText(_): set(path + '.content', new JsonString(value));
      case _: null;
    }
  }

  static function setLabel(n: Node, path: String, value: String): Null<kernel.ops.Ops.Op> {
    return switch n.k {
      case NButton(_): set(path + '.label', new JsonString(value));
      case _: null;
    }
  }

  static function setPlaceholder(n: Node, path: String, value: String): Null<kernel.ops.Ops.Op> {
    return switch n.k {
      case NInput(_): set(path + '.placeholder', new JsonString(value));
      case _: null;
    }
  }

  static function setSrc(n: Node, path: String, value: String): Null<kernel.ops.Ops.Op> {
    return switch n.k {
      case NImg(_): set(path + '.src', new JsonString(value));
      case _: null;
    }
  }

  static function setAlt(n: Node, path: String, value: String): Null<kernel.ops.Ops.Op> {
    return switch n.k {
      case NImg(_): set(path + '.alt', new JsonString(value));
      case _: null;
    }
  }

  static function setDir(n: Node, path: String, value: String): Null<kernel.ops.Ops.Op> {
    var dir = Ir.readDir(value);
    if (dir == null) return null;
    return switch n.k {
      case NStack(_): set(path + '.dir', new JsonString(Ir.dirName(dir)));
      case _: null;
    }
  }

  static function setGap(n: Node, path: String, value: String): Null<kernel.ops.Ops.Op> {
    var gap = Ir.readSpace(value);
    if (gap == null) return null;
    return switch n.k {
      case NStack(_) | NGrid(_): set(path + '.gap', new JsonString(Ir.spaceName(gap)));
      case _: null;
    }
  }

  static function setCols(n: Node, path: String, value: String): Null<kernel.ops.Ops.Op> {
    var cols = Ir.readCols(value);
    if (cols == null) return null;
    return switch n.k {
      case NGrid(_): set(path + '.cols', new JsonString(Ir.colsName(cols)));
      case _: null;
    }
  }

  static function setRole(n: Node, path: String, value: String): Null<kernel.ops.Ops.Op> {
    var role = Ir.readRole(value);
    if (role == null) return null;
    return switch n.k {
      case NText(_) | NButton(_):
        set(path + '.role', new JsonString(Ir.roleName(role)));
      case _: null;
    }
  }

  // The op constructor — one Set patch per property. The inverse is
  // the same path set back to its previous value. The dispatch layer
  // applies it, the fold re-runs.
  static function set(path: String, v: JsonValue): kernel.ops.Ops.Op {
    var id = 'set:' + path;
    return new kernel.ops.Ops.Op(id, id, [new kernel.ops.Ops.PatchItem(path, PatchVerb.Set, null, v)],
      [new kernel.ops.Ops.PatchItem(path, PatchVerb.Set, v, null)], 0, 0);
  }

  // Find a node by id in the document tree.
  static function nodeAt(rt: Rt, id: String): Null<Node> {
    return findNode(rt.app.root, id);
  }

  static function findNode(n: Node, id: String): Null<Node> {
    if (n.id == id) return n;
    var entries = kids(n);
    for (e in entries) {
      var found = findNode(childToNode(e), id);
      if (found != null) return found;
    }
    return null;
  }

  static function childToNode(e: ChildEntry): Node {
    return {id: e.id, k: e.k, style: e.style, role: e.role};
  }

  static function kids(n: Node): Array<ChildEntry> {
    return switch n.k {
      case NStack(_, _, k): k;
      case NGrid(_, _, k): k;
      case NEach(_, k): k;
      case NScreen(_, k): k;
      case _: [];
    }
  }
}