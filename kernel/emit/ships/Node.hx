package kernel.emit.ships;

import kernel.emit.Target;
import kernel.emit.Target.Unit;

// The manifest row: a project a package manager can install, and nothing above
// it. No lockfile — a lockfile is a resolution, not a declaration, and pinning
// one here would make an emit a function of the day it ran. No host config: a
// vendor's file name is a fact about a vendor, so it lives in a row of its own
// or nowhere, and never in the interface, the registry or the walk.
//
// The dependency table is keyed by the frame's **extension**, not its name: what
// a project must install is a fact about the language its units are written in,
// so a sixth frame is placed by what it emits. This is the same reading `static`
// takes of the same seat.
class Node implements kernel.emit.Ship {
  public function new() {}

  public function name(): String return "node";

  // A frame that already answered a manifest keeps it. Two units at one path is
  // not a merge — the second silently overwrites the first wherever the list is
  // written — and the frame's own manifest carries the scripts its toolchain
  // requires, which this row cannot know and must not invent.
  public function project(t: Target, us: Array<Unit>): Array<Unit> {
    for (u in us) if (u.path == PATH) return us;
    return us.concat([{path: PATH, body: manifest(deps(t.ext()))}]);
  }

  static inline var PATH = "package.json";

  // A major, not a range and not a pin: an emitted project must install on the
  // day it is emitted, and the day a language majors this table moves. The same
  // fact `Next.MANIFEST` states for the frame that carries its own.
  static function deps(ext: String): Array<{n: String, v: String}> {
    return switch ext {
      case ".jsx": [{n: "react", v: "^19.0.0"}, {n: "react-dom", v: "^19.0.0"}];
      case ".svelte": [{n: "svelte", v: "^5.0.0"}];
      case ".vue": [{n: "vue", v: "^3.5.0"}];
      // A language that installs nothing still answers a manifest: the row was
      // selected, and "nothing to install" is a declaration.
      default: [];
    };
  }

  // No version and no title: both would be strings this row invented, and only
  // the document may name a creation. `private` is what lets a manifest stand
  // without either.
  static function manifest(ds: Array<{n: String, v: String}>): String {
    var rows = [for (d in ds) '    "${d.n}": "${d.v}"'].join(",\n");
    return '{\n  "name": "app",\n  "private": true,\n'
      + '  "dependencies": {' + (rows == "" ? "}" : '\n$rows\n  }') + "\n}\n";
  }
}
