package kernel.emit.skins;

import kernel.emit.Skin.Coat;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The declaration block on the element itself. This is the row the product
// emitted before a skin existed, so it is the identity: the goldens and
// `parity.txt` are byte-identical across this change, and any drift here is the
// defect rather than a new rendering.
//
// What the declarations are is `Skin.decls`, shared with every other row.
// `Web.css` and `React.paint` held one copy each of that composition; a frame
// now asks the skin and spells the answer, which is what makes the third and
// fourth rows reachable without editing a frame.
class Inline implements kernel.emit.Skin {
  public function new() {}

  public function name(): String return "inline";

  // The whole block on the node, and no name: there is nowhere else for it to
  // go, which is what makes this the identity row.
  public function paint(id: NodeId, role: Role, st: Style, lead: String): Coat {
    return {css: kernel.emit.Skin.decls(st, lead), cls: ""};
  }

  // Nothing beside the component: every declaration is already on its node.
  public function units(): Array<Unit> return [];
}
