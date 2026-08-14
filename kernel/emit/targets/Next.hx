package kernel.emit.targets;

import kernel.emit.Target;
import kernel.emit.Target.Screen;
import kernel.emit.Target.Built;
import kernel.emit.Target.Kid;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The React target placed in a project. Every element and every action below is
// React's answer, forwarded — this file renders nothing, so a fix to a JSX seat
// reaches both stacks and cannot reach one. What it owns is the tree: where the
// route file sits, the directive that makes it a client component, and the
// manifest without which the project does not install.
//
// Forwarded rather than inherited. `extends React` would give the twenty-one
// renderings for free and take the compile refusal with them: a constructor
// added to the grammar would be silently answered here by a parent that never
// saw it. Spelling each seat keeps this target in the set that breaks when the
// grammar grows, which is the property the interface exists for.
class Next implements Target {
  // One React, held for the life of the target: the renderings are pure
  // functions of their arguments, so nothing accumulates in it.
  final r = new React();

  public function new() {}

  public function name(): String return "next";

  // The route file is JSX, so the unit's language is React's. Named once here
  // and read by tree(), never written a second time.
  public function ext(): String return r.ext();

  // Forwarded: every rendering below is React's, so the skin the walk hands
  // over must reach the target that spells the attribute.
  public function skin(k: kernel.emit.Skin): Void {
    r.skin(k);
  }

  // --- the project ------------------------------------------------------

  // The app router loads a route from `app/page`, and a component that holds a
  // hook must carry the client directive as the file's **first statement** —
  // before the imports the unit opens with. That is placement, not assembly,
  // which is why it lands here and not in `file`.
  //
  // The directive is unconditional. A document with no state emits no hook and
  // would run as a server component, but deciding that means scanning React's
  // output for the hook that makes it one — a target reading another target's
  // strings. A client component is always correct; the narrower case is an
  // optimisation this target has no way to see.
  public function tree(unit: String): Array<Unit> {
    return [
      {path: "app/page" + ext(), body: '"use client";\n\n' + unit},
      {path: "app/layout" + ext(), body: LAYOUT},
      {path: "package.json", body: MANIFEST}
    ];
  }

  // The framework's floor, and nothing above it: without a root layout the
  // build refuses, and without a manifest naming next the project does not
  // install. `next.config` is absent because it is optional and an empty one
  // states nothing. No title: a name for the creation would be a string this
  // target invented, and only the document may name a creation.
  static final LAYOUT = 'export default function RootLayout({ children }) {\n'
    + '  return (\n'
    + '    <html lang="en">\n'
    + '      <body>{children}</body>\n'
    + '    </html>\n'
    + '  );\n'
    + '}\n';

  // The one fact in this target that is not derived: an emitted project must
  // install on the day it is emitted, so the dependencies carry a major. A
  // major ages — the day the framework majors, this line moves.
  static final MANIFEST = '{\n'
    + '  "name": "app",\n'
    + '  "private": true,\n'
    + '  "scripts": {\n'
    + '    "dev": "next dev",\n'
    + '    "build": "next build",\n'
    + '    "start": "next start"\n'
    + '  },\n'
    + '  "dependencies": {\n'
    + '    "next": "^16.0.0",\n'
    + '    "react": "^19.0.0",\n'
    + '    "react-dom": "^19.0.0"\n'
    + '  }\n'
    + '}\n';

  // --- expressions ------------------------------------------------------

  public function lit(v: Val): String return r.lit(v);
  public function read(c: CellId): String return r.read(c);
  public function field(name: String): String return r.field(name);

  // --- unit assembly ----------------------------------------------------

  public function state(id: CellId, ty: Ty, init: Val): String return r.state(id, ty, init);
  public function derive(id: CellId, ty: Ty, from: String): String return r.derive(id, ty, from);
  public function handler(name: String, body: String, row: Bool): String return r.handler(name, body, row);
  public function file(states: Array<String>, derives: Array<String>,
                       handlers: Array<String>, body: String): String
    return r.file(states, derives, handlers, body);

  // --- nodes ------------------------------------------------------------

  public function stack(id: NodeId, dir: Dir, gap: SpaceRank, kids: Array<Kid>, st: Style,
                        role: Role): String
    return r.stack(id, dir, gap, kids, st, role);
  public function text(id: NodeId, content: String, bound: Null<String>, st: Style,
                       role: Role): String
    return r.text(id, content, bound, st, role);
  public function button(id: NodeId, label: String, bound: Null<String>, on: String, row: Bool,
                         st: Style, role: Role): String
    return r.button(id, label, bound, on, row, st, role);
  public function checkout(id: NodeId, label: String, list: CellId, bound: Null<String>,
                           st: Style, role: Role): String
    return r.checkout(id, label, list, bound, st, role);
  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style,
                        role: Role): String
    return r.input(id, cell, placeholder, st, role);
  public function each(id: NodeId, src: String, kids: Array<Kid>, st: Style, role: Role): String
    return r.each(id, src, kids, st, role);
  public function img(id: NodeId, src: String, alt: String, st: Style, role: Role): String
    return r.img(id, src, alt, st, role);
  public function grid(id: NodeId, cols: Cols, gap: SpaceRank, kids: Array<Kid>, st: Style,
                       role: Role): String
    return r.grid(id, cols, gap, kids, st, role);
  public function screen(id: NodeId, at: CellId, kids: Array<Screen>, st: Style): String
    return r.screen(id, at, kids, st);

  // --- actions ----------------------------------------------------------

  public function set(cell: CellId, to: Val): String return r.set(cell, to);
  public function toggle(p: Path): String return r.toggle(p);
  public function incr(cell: CellId): String return r.incr(cell);
  public function append(list: CellId, seq: CellId, row: Array<Built>,
                         resets: Array<Built>): String return r.append(list, seq, row, resets);
  public function drop(list: CellId, key: String): String return r.drop(list, key);
  public function patch(p: Path, to: Val): String return r.patch(p, to);
  public function move(from: CellId, to: CellId, key: String, before: Null<String>): String
    return r.move(from, to, key, before);
}
