package kernel.emit;

// The registry, as data, in its own module — apart from the interface it lists.
//
// Why apart. A module-level array is a static initializer: loading the module
// that holds it constructs every entry. `kernel.eval.Site` renders through the
// `html` entry, so the served page's runtime build reaches this package; while
// the array stood beside the interface, that reach instantiated all five targets
// and the js build (dce std, which only strips the standard library) shipped the
// four emitters a served page can never call — 45,793 bytes, 15% of the runtime.
// Split, `Target` is types only and costs a served page nothing; a build pays
// for a target exactly when it names one.
//
// Adding a target adds one line here and one file under targets/, and touches no
// existing target. An array — not a Map — because the order the picker offers is
// the order written here, and Haxe's StringMap states no order; a Map plus a
// second array of names would be one fact with two homes.
private final reg: Array<Target> = [
  // The served page leads: it is the stack the creation already runs on, and the
  // one whose output needs no toolchain to look at.
  new kernel.emit.targets.Html(),
  new kernel.emit.targets.React(),
  // Next sits beside React because it is React's project form: the picker
  // offers the component and the project it drops into, in that order.
  new kernel.emit.targets.Next(),
  new kernel.emit.targets.Svelte(),
  new kernel.emit.targets.Vue(),
  // The WordPress division: the migration on-ramp. A creator meets a user where
  // the user already is — inside WordPress — and the IR holds the canonical
  // structure, so the same document reaches the web target and WP together.
  // The DOM seam: a custom element that runs anywhere — inside React, Vue,
  // or a plain HTML page with no framework.
  new kernel.emit.targets.Lit(),
  new kernel.emit.targets.Wp()
];

// The skins, listed the same way and for the same reason: a row here and a file
// under skins/, and no target changes. `inline` leads because it is the identity
// row — the bytes the product emitted before a skin was a parameter.
//
// Constructors rather than instances, which the targets above do not need: a
// skin that hoists declarations collects them over one walk, so a shared row
// would carry one document's rules into the next document's stylesheet. Every
// read below hands back a fresh row, and a caller that emits twice asks twice.
private final skinReg: Array<Void -> Skin> = [
  function() return new kernel.emit.skins.Inline(),
  function() return new kernel.emit.skins.Sheet(),
  function() return new kernel.emit.skins.Util(),
  // Tailwind CSS: real utility classes, no local sheet (CDN/CLI)
  function() return new kernel.emit.skins.Tailwind(),
  // Uno CSS: a Tailwind-compatible engine, so it reuses Tailwind's classes
  function() return new kernel.emit.skins.Uno(),
  // Tachyons: real utility classes, no local sheet (one shared stylesheet)
  function() return new kernel.emit.skins.Tachyons()
];

// The ships, the third list and the same shape. Instances rather than
// constructors: a row is handed the units it transforms and keeps nothing, so
// unlike a skin it cannot carry one project into the next. `static` leads
// because it is the identity row — a directory, and no step above it.
private final shipReg: Array<Ship> = [
  new kernel.emit.ships.Static(),
  new kernel.emit.ships.Node()
];

// A copy, so a caller cannot reorder or extend the registry by holding it.
function registry(): Array<Target> {
  return reg.copy();
}

function find(name: String): Null<Target> {
  for (t in reg) if (t.name() == name) return t;
  return null;
}

function skins(): Array<Skin> {
  return [for (f in skinReg) f()];
}

function skin(name: String): Null<Skin> {
  for (f in skinReg) {
    var k = f();
    if (k.name() == name) return k;
  }
  return null;
}

function ships(): Array<Ship> {
  return shipReg.copy();
}

function ship(name: String): Null<Ship> {
  for (s in shipReg) if (s.name() == name) return s;
  return null;
}
