package ui;

import kernel.ir.Ir;
import kernel.eval.*;
import kernel.eval.Eval.Rt;
import kernel.eval.Eval.Stepped;
import kernel.canonical.*;

// EvalExt — extensions to the evaluator for the UI layer.
//
// The evaluator (kernel/eval/Eval.hx) is the product's fold. It takes
// an App and produces an Rt. The UI layer needs a few more reads over
// that Rt — finding a node by id, listing kids, reading the active
// screen — and these belong beside the evaluator, not inside it (the
// evaluator stays headless; the UI layer reads its output).

class Eval {
  // The evaluator's slots — exposed as a static for the UI
  public static var slots: Map<String, String> = new Map();

  // Find a node by id in the document tree.
  public static function nodeAt(rt: Rt, id: String): Null<Node> {
    return findNode(rt.app.root, id);
  }

  static function findNode(n: Node, id: String): Null<Node> {
    if (n.id == id) return n;
    var entries = kids(n);
    for (e in entries) {
      var child: Node = {id: e.id, k: e.k, style: e.style, role: e.role};
      var found = findNode(child, id);
      if (found != null) return found;
    }
    return null;
  }

  // The kids of a node — the structural children, not the evaluated
  // slots. This is the tree the layers panel renders.
  public static function kids(n: Node): Array<ChildEntry> {
    return switch n.k {
      case NStack(_, _, k): k;
      case NGrid(_, _, k): k;
      case NEach(src, k): k;
      case NScreen(at, k): k;
      case _: [];
    }
  }

  // The active screen of an NScreen node. Reads the cell the document
  // writes the current screen id into. Falls back to the first screen.
  public static function activeScreen(rt: Rt, n: Node): Null<Node> {
    return switch n.k {
      case NScreen(at, kids):
        if (kids.length == 0) return null;
        var active = activeScreenId(n);
        for (s in kids) if (s.id == active) return {id: s.id, k: s.k, style: s.style, role: s.role};
        var s = kids[0];
        return {id: s.id, k: s.k, style: s.style, role: s.role};
      case _: null;
    }
  }

  static function activeScreenId(n: Node): String {
    return switch n.k {
      case NScreen(at, kids):
        if (kids.length > 0) kids[0].id else "";
      case _: "";
    }
  }

  // Re-export the evaluator's init so the UI layer can create an Rt.
  public static function init(app: App): Rt {
    var rt = kernel.eval.Eval.init(app);
    // Copy the slots from the evaluator
    slots = rt.slots;
    return rt;
  }

  // Re-export kids for Sites listing
  public static function kidsOf(n: Node): Array<ChildEntry> {
    return kids(n);
  }

  // Re-export press so the UI layer can dispatch button actions.
  public static function press(rt: Rt, cell: String): Stepped {
    return kernel.eval.Eval.press(rt, cell);
  }
}
