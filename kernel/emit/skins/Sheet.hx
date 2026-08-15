package kernel.emit.skins;

import kernel.emit.Skin.Coat;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// One rule per named part, in a stylesheet beside the component. The
// declarations are `Skin.decls` — the same block `inline` writes onto the
// element — so the two rows differ in where the text lands and in nothing else.
//
// This is the row `role` was for: a node with no name has nothing to hang a
// class on, which is why the product wrote `style="…"` by accident for as long
// as it did.
//
// A row holds the walk's collected rules, so it is good for exactly one emit.
// `Registry.skin` answers a fresh row per call and the fixture asks per project;
// a row reused across two documents writes the first document's rules into the
// second's sheet, which the gate reads as a class defined and never used.
class Sheet implements kernel.emit.Skin {
  // First-appearance order, which is the walk's order: the sheet reads down the
  // page's parts the way the walk met them. An Array, not the lookup below,
  // because a Map states no order — and the ordinal on every rule is what makes
  // that gateable, since two processes of one runtime key a Map alike and the
  // cross-process comparison alone would not see the shuffle.
  final rules: Array<{cls: String, css: String}> = [];
  // The reverse read, so a part painted twice is one rule. Keyed by role and
  // declarations both: two roles that happen to paint alike stay two names, so
  // the sheet reads as the document's parts rather than as its coincidences.
  final seen = new Map<String, String>();

  public function new() {}

  public function name(): String return "sheet";

  public function paint(id: NodeId, role: Role, st: Style, lead: String): Coat {
    var css = kernel.emit.Skin.decls(st, lead);
    // Nothing to say about this node: no rule, and no class to reference one.
    if (css == "") return {css: "", cls: ""};
    var key = Ir.roleName(role) + " " + css; // + CSS
    var have = seen.get(key);
    if (have != null) return {css: "", cls: have};
    // The name is the part plus its ordinal — read off the document, so the
    // same document names the same classes wherever it is emitted, and a
    // person reading the sheet reads the page's structure.
    var cls = Ir.roleName(role) + "-" + (rules.length + 1);
    seen.set(key, cls);
    rules.push({cls: cls, css: css});
    return {css: "", cls: cls};
  }

  // One unit, and only where the document painted something: an empty
  // stylesheet is a file the owner has to explain.
  public function units(): Array<Unit> {
    if (rules.length == 0) return [];
    var b = new StringBuf();
    for (r in rules) {
      b.add('.${r.cls} {\n');
      for (d in r.css.split(";")) if (d != "") b.add('  $d;\n');
      b.add("}\n");
    }
    return [{path: "app.css", body: b.toString()}];
  }
}
