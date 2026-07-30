package tests;

import kernel.emit.Emit;
import kernel.ir.Parse;

// The gate's fixture writer: one emitted project per (document, target) pair,
// written into a directory the caller names. The gate runs it twice, into two
// directories, from two processes — byte stability is a property of the
// output, so it cannot be proven inside the process that produced it.
//
// A project is a directory even where it holds one file: a target answers a
// tree, and one shape for both keeps `diff -r` reading the same law over a
// component and over a route layout.
//
// The target list is never written here: it is `Target.registry()` in its own
// order, so registering a target adds files to the golden tree and touches no
// line of this file (the property task 5 rests on).
class Emitted {
  // The document set. Order is written here because the emitted filenames
  // carry it and a stable listing is what `diff -r` reads.
  //
  // The four goldens are the parse tests' own documents. `corpus/todos.json`
  // is here because it is the only document that exercises the repeater, the
  // append and a row-scoped path — the three seats where the walk hands a
  // target something no golden holds.
  static final DOCS = [
    "kernel/tests/golden/counter.json",
    "kernel/tests/golden/kitchen.json",
    "kernel/tests/golden/styled.json",
    "kernel/tests/golden/tip.json",
    "kernel/corpus/todos.json"
  ];

  static function main() {
    var arg = Sys.args()[0];
    if (arg == "names") {
      for (t in kernel.emit.Target.registry()) Sys.println(t.name());
      return;
    }
    if (arg == null) {
      Sys.println("emitted: <dir> | names");
      Sys.exit(2);
    }
    write(arg);
  }

  static function write(dir: String) {
    for (path in DOCS) {
      var a = switch Parse.parseApp(sys.io.File.getContent(path)) {
        case PApp(a): a;
        case PRefusal(r): throw '$path refused: ${r.render()}';
      };
      for (t in kernel.emit.Target.registry()) {
        var proj = stem(path) + "." + t.name();
        for (u in t.tree(Emit.app(a, t))) {
          save(dir + "/" + proj + "/" + u.path, u.body);
          Sys.println(proj + "/" + u.path);
        }
      }
    }
  }

  // A unit's path may name directories no one created, so the fixture creates
  // them where it writes — one place, rather than a target knowing what a
  // filesystem is.
  static function save(path: String, body: String) {
    var cut = path.lastIndexOf("/");
    var cur = "";
    for (part in path.substring(0, cut).split("/")) {
      cur = cur == "" ? part : cur + "/" + part;
      if (!sys.FileSystem.exists(cur)) sys.FileSystem.createDirectory(cur);
    }
    sys.io.File.saveContent(path, body);
  }

  static function stem(path: String): String {
    var slash = path.lastIndexOf("/");
    var dot = path.lastIndexOf(".");
    return path.substring(slash + 1, dot);
  }
}
