package kernel.emit;

import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// The coat a skin puts on one node: the declarations that belong on the element
// itself, and the class names that reach it from elsewhere. Both, because
// a skin is free to split a node's paint between the two — `inline` writes the
// whole block and no class, `sheet` writes one class and no block, and a skin
// that wanted both is expressible without a third field.
//
// `css` is a declaration block in CSS syntax (`a:b;c:d`), not an attribute: the
// frame spells the attribute, because JSX takes an object where a template
// takes a string. `cls` is space-separated, which is the one spelling every
// frame's class attribute shares.
typedef Coat = {
  var css: String;
  var cls: String;
}

// A skin decides *where* a declaration is written; a frame decides what
// component language it is written in. They are orthogonal, so neither holds a
// case over the other: five frames and three skins are fifteen renderings and
// zero branches.
//
// The value is never the skin's. `Scale` remains the single source of every
// number, colour and rank; a skin renders the same token three ways and can
// express nothing `Scale` cannot. One that could has become a theme.
interface Skin {
  // The registry key. One lexicon word, lowercase: "inline", "sheet", "util".
  function name(): String;

  // One node's paint. `lead` is the frame's own contribution — the flex or grid
  // declarations a container needs — arriving as a block so a skin that hoists
  // declarations into a sheet hoists those too. `id` and `role` are the node's
  // handles: a skin that names a class derives the name from them.
  function paint(id: NodeId, role: Role, st: Style, lead: String): Coat;

  // The stylesheet units the project needs beside its component, answered after
  // the walk — a skin that writes classes has collected them by then. `inline`
  // answers none, which is why the goldens hold.
  function units(): Array<Unit>;
}

// The declarations one node paints, composed once for every row. Where they are
// written is the skin's; what they are is not — so this stands beside the
// interface rather than inside a row, and two rows differing here would be two
// appearances, which the computed-style law refuses.
//
// The frame's own declarations lead, so a node's authored paint overrides the
// container rule it sits in — later wins in a declaration block.
function decls(st: Style, lead: String): String {
  var own = Scale.cssOf(st);
  var all = lead == "" ? own : (own == "" ? lead : '$lead;$own');
  // A measure is a column, and a column sits in its page: max-width alone
  // flushes it to the start.
  switch st.measure {
    case Some(MeFull) | None:
    case Some(_): all = all == "" ? "margin-inline:auto" : '$all;margin-inline:auto';
  }
  return all;
}
