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
  new kernel.emit.targets.Vue()
];

// A copy, so a caller cannot reorder or extend the registry by holding it.
function registry(): Array<Target> {
  return reg.copy();
}

function find(name: String): Null<Target> {
  for (t in reg) if (t.name() == name) return t;
  return null;
}
