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
// The target list is never written here: it is `Registry.registry()` in its own
// order, so registering a target adds files to the golden tree and touches no
// line of this file (the property task 5 rests on).
class Emitted {
  // The parse tests' own four documents, written here because they are this
  // fixture's, named one by one and not a directory.
  static final GOLDEN = [
    "kernel/tests/golden/counter.json",
    "kernel/tests/golden/kitchen.json",
    "kernel/tests/golden/styled.json",
    "kernel/tests/golden/tip.json"
  ];

  // The corpus half is never written here. `tests.Parity.corpus()` reads the
  // directory, and this fixture, `tests.TestCorpus` and the parity golden are
  // three renderings of that one read — a document nobody emits is a document
  // no target is proven to render, which is what a hand-copied list produced.
  // Order is `Parity.corpus()`'s, stated there, because the emitted filenames
  // carry it and a stable listing is what `diff -r` reads.
  static function docs(): Array<String> {
    return GOLDEN.concat([for (n in Parity.corpus()) '${Parity.DIR}/${n}.json']);
  }

  static function main() {
    var arg = Sys.args()[0];
    if (arg == "names") {
      for (t in kernel.emit.Registry.registry()) Sys.println(t.name());
      return;
    }
    if (arg == null) {
      Sys.println("emitted: <dir> | names");
      Sys.exit(2);
    }
    write(arg);
  }

  static function write(dir: String) {
    for (path in docs()) {
      var a = switch Parse.parseApp(sys.io.File.getContent(path)) {
        case PApp(a): a;
        case PRefusal(r): throw '$path refused: ${r.render()}';
      };
      for (t in kernel.emit.Registry.registry()) {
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

  // The stem carries the whole path, never the basename. Two documents in
  // different directories may share a name, and a basename stem writes both
  // into one project directory: the second overwrites the first, nothing
  // throws, and `diff -r` then compares a tree that is silently one document
  // short — a gate passing on output that was never produced. The path is
  // injective, so the stem made from it is; no rule and no exception, which is
  // what keeps it true of a corpus level nobody has added yet.
  static function stem(path: String): String {
    var dot = path.lastIndexOf(".");
    return StringTools.replace(path.substring(0, dot), "/", "_");
  }
}
