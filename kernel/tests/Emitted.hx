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

  // The recorded generations. A tape record is a document the grammar already
  // accepted, so it needs no gate of its own here — but it is not a golden and
  // never becomes one: a re-sweep rewrites these bytes, so `diff -r` over them
  // would compare the provider's mood.
  public static final TAPE = "kernel/golem/tape";

  static function main() {
    var arg = Sys.args()[0];
    if (arg == "names") {
      for (t in kernel.emit.Registry.registry()) Sys.println(t.name());
      return;
    }
    if (arg == "skins") {
      for (k in kernel.emit.Registry.skins()) Sys.println(k.name());
      return;
    }
    if (arg == "tape") {
      if (Sys.args()[1] == null) {
        Sys.println("emitted: tape <dir>");
        Sys.exit(2);
      }
      tape(Sys.args()[1]);
      return;
    }
    // A skin is a parameter of the emit, so the fixture takes it as one. The
    // bare directory keeps meaning `inline`: the goldens are that row's bytes
    // and a second row must not be able to move them.
    if (arg == "skin") {
      if (Sys.args()[1] == null || Sys.args()[2] == null) {
        Sys.println("emitted: skin <name> <dir>");
        Sys.exit(2);
      }
      write(Sys.args()[2], Sys.args()[1]);
      return;
    }
    if (arg == "ships") {
      for (s in kernel.emit.Registry.ships()) Sys.println(s.name());
      return;
    }
    // A ship is the third parameter, so the fixture takes all three. The bare
    // directory keeps meaning frame × `inline` × no ship: the goldens are that
    // emit's bytes and a row added to either of the other two registries must
    // not be able to move them.
    if (arg == "ship") {
      if (Sys.args()[1] == null || Sys.args()[2] == null || Sys.args()[3] == null) {
        Sys.println("emitted: ship <name> <skin> <dir>");
        Sys.exit(2);
      }
      write(Sys.args()[3], Sys.args()[2], Sys.args()[1]);
      return;
    }
    if (arg == null) {
      Sys.println("emitted: <dir> | skin <name> <dir> | ship <name> <skin> <dir>"
        + " | tape <dir> | names | skins | ships");
      Sys.exit(2);
    }
    write(arg);
  }

  // Every accepted recording through every registered target. A refused record
  // is printed and stepped over rather than thrown on: the sweep's refusals are
  // the record's own result, and a fixture writer that dies on one cannot show
  // the thirteen beside it.
  static function tape(dir: String) {
    var names = sys.FileSystem.readDirectory(TAPE);
    names.sort(Reflect.compare);
    for (n in names) {
      if (!StringTools.endsWith(n, ".json")) continue;
      var rec = haxe.Json.parse(sys.io.File.getContent('$TAPE/$n'));
      var stem = n.substring(0, n.length - 5);
      var doc: String = rec.app;
      if (rec.verdict != "accepted" || doc == null || doc == "") {
        Sys.println('skip $stem: ${rec.verdict}');
        continue;
      }
      switch Parse.parseApp(doc) {
        case PRefusal(r): Sys.println('skip $stem: ${r.render()}');
        case PApp(a):
          for (t in kernel.emit.Registry.registry()) {
            var proj = stem + "." + t.name();
            for (u in t.tree(Emit.app(a, t, new kernel.emit.skins.Inline()))) {
              save(dir + "/" + proj + "/" + u.path, u.body);
              Sys.println(proj + "/" + u.path);
            }
          }
      }
    }
  }

  // A project is the frame's tree plus whatever the skin needs beside it. The
  // skin is asked for a fresh row per project, because a row that hoists
  // declarations collects them over one walk and is spent afterwards.
  static function write(dir: String, skin: String = "inline", ship: String = "") {
    for (path in docs()) {
      var a = switch Parse.parseApp(sys.io.File.getContent(path)) {
        case PApp(a): a;
        case PRefusal(r): throw '$path refused: ${r.render()}';
      };
      for (t in kernel.emit.Registry.registry()) {
        var k = kernel.emit.Registry.skin(skin);
        if (k == null) throw 'no skin row named $skin';
        var proj = stem(path) + "." + t.name();
        // No ship named is the frame × skin emit, which is what the goldens
        // are. A host row is asked for only when the caller names one, so a
        // third registry cannot move bytes the other two produced.
        var us = if (ship == "") t.tree(Emit.app(a, t, k)).concat(k.units()) else {
          var s = kernel.emit.Registry.ship(ship);
          if (s == null) throw 'no ship row named $ship';
          Emit.project(a, t, k, s);
        }
        for (u in us) {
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
    var parts = path.substring(0, cut).split("/");
    var cur = parts[0] == "" ? "/" : "";
    for (part in parts) {
      if (part == "") continue;
      cur = cur == "/" ? "/" + part : (cur == "" ? part : cur + "/" + part);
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
