package;

import kernel.ir.Ir;
import kernel.eval.*;
import kernel.eval.Eval.Rt;
import kernel.canonical.*;

// Say — reads a node's properties as (name, value) pairs.
//
// The inspector, layers, and code view all need to show "what is true
// about this node." Say is that read. It is a pure projection of the
// IR — it writes nothing, stores nothing, and its output is a function
// of the node and the Rt alone.
//
// A node's properties are the union of:
//   - The structural fields every node shares (id, kind, role)
//   - The kind-specific fields (content for text, label for button, ...)
//   - The evaluated slots (what the evaluator folded into its seats)
//
// The grain is the parameter: one row per editable property, exactly
// the grain D127 mandates.

class Say {
  // A property row — the inspector renders one DOM row per Prop.
  public static function rows(rt: Rt, n: Node): Array<Prop> {
    var out: Array<Prop> = [];
    // Structural fields first
    out.push({name: 'id', value: n.id, kind: PId, editable: false});
    out.push({name: 'kind', value: Ir.kindName(n.k), kind: PKind, editable: false});
    switch n.role {
      case RNone:
      case r: out.push({name: 'role', value: Ir.roleName(r), kind: PRole, editable: true});
    }
    // Kind-specific fields
    switch n.k {
      case NStack(dir, gap, kids):
        out.push({name: 'dir', value: Ir.dirName(dir), kind: PDir, editable: true});
        out.push({name: 'gap', value: Ir.spaceName(gap), kind: PGap, editable: true});
        out.push({name: 'kids', value: '${kids.length}', kind: PCount, editable: false});

      case NGrid(cols, gap, kids):
        out.push({name: 'cols', value: '${Ir.colsCount(cols)}', kind: PCols, editable: true});
        out.push({name: 'gap', value: Ir.spaceName(gap), kind: PGap, editable: true});
        out.push({name: 'kids', value: '${kids.length}', kind: PCount, editable: false});

      case NText(content):
        var slot = ui.Eval.slots.get(Ir.seat(n.id, SText));
        out.push({name: 'text', value: slot != null ? slot : content, kind: PText, editable: true});

      case NButton(label, act):
        out.push({name: 'label', value: label, kind: PLabel, editable: true});
        out.push({name: 'act', value: Ir.actName(act), kind: PAct, editable: false});

      case NInput(cell, placeholder):
        out.push({name: 'cell', value: cell, kind: PCell, editable: false});
        out.push({name: 'placeholder', value: placeholder, kind: PPlaceholder, editable: true});

      case NImg(src, alt):
        out.push({name: 'src', value: src, kind: PSrc, editable: true});
        out.push({name: 'alt', value: alt, kind: PAlt, editable: true});

      case NEach(src, kids):
        out.push({name: 'src', value: src, kind: PCell, editable: false});
        out.push({name: 'kids', value: '${kids.length}', kind: PCount, editable: false});

      case NCheckout(label, list):
        out.push({name: 'label', value: label, kind: PLabel, editable: true});
        out.push({name: 'list', value: list, kind: PCell, editable: false});

      case NScreen(at, kids):
        out.push({name: 'at', value: at, kind: PCell, editable: false});
        out.push({name: 'screens', value: '${kids.length}', kind: PCount, editable: false});
    }
    return out;
  }

  // The short value a layer row shows — the node's "essence" in one
  // string. A text node shows its text; a button shows its label; a
  // container shows its child count.
  public static function val(rt: Rt, n: Node): String {
    return switch n.k {
      case NText(content):
        var slot = ui.Eval.slots.get(Ir.seat(n.id, SText));
        slot != null ? slot : content;
      case NButton(label, _): label;
      case NStack(_, _, kids): '${kids.length}';
      case NGrid(_, _, kids): '${kids.length}';
      case NEach(src, kids):
        switch rt.cells.get(src) { case VList(_, its): '${its.length}'; case _: '0'; }
      case NScreen(_, kids): '${kids.length}';
      case NInput(_, ph): ph;
      case NImg(src, _): src;
      case NCheckout(label, _): label;
    }
  }

  // The kind name as a short noun — the layers panel shows this.
  public static function kind(n: Node): String return Ir.kindName(n.k);
}

// A property row — the unit the inspector renders.
typedef Prop = {
  var name: String;
  var value: String;
  var kind: PropKind;
  var editable: Bool;
}

// The closed property kind set. A new kind is a decision, not a
// convenience — it widens the inspector's switch.
enum PropKind {
  PId; PKind; PRole; PDir; PGap; PCols; PCount; PText; PLabel; PAct; PCell;
  PPlaceholder; PSrc; PAlt;
}