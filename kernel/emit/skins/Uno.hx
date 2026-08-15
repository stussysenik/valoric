package kernel.emit.skins;

import kernel.emit.Skin.Coat;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.ir.Ir.SpaceRank;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// Uno CSS is a Tailwind-compatible utility engine: every class this skin
// emits is a Tailwind class, and a page built under Uno is built under the
// same vocabulary. The two skins differ only in registry key — which serving
// engine compiles the utilities — not in the class names, so this skin emits
// the Tailwind skin's bytes and a change to one is a change to both.
//
// Because the class names are identical, this skin delegates its split to the
// Tailwind skin's. A production Uno skin would layer Uno's own shorthands
// (`text-red`, `i-…` icons) on top of this shared base.
class Uno implements kernel.emit.Skin {
  public function new() {}

  public function name(): String return "uno";

  // The frame's own declarations stay on the element; the scale's paint
  // becomes Tailwind-compatible utility classes via the shared split.
  public function paint(id: NodeId, role: Role, st: Style, lead: String): Coat {
    return {css: lead, cls: [for (r in Tailwind.split(st)) r.cls].join(" ")};
  }

  // No local CSS file — Uno compiles its utilities at build time, so the
  // bytes are the same beside every project and one engine build serves all.
  public function units(): Array<Unit> {
    return [];
  }
}
