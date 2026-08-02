package tests;

import kernel.canonical.Canonical;
import kernel.ir.Ir;
import kernel.ir.Lisp;
import kernel.ir.Parse;
import kernel.ir.Ser;

// The round trip is the whole claim: a document printed as s-expressions and
// read back must serialize to the same canonical bytes it started from.
//
// Byte identity is the only assertion worth making here. A structural compare
// would pass on a reader that silently dropped a style token or reordered a
// repeater's kids, which is exactly the class of loss the text surface can
// introduce and the class no rendering would show until a page was wrong.
//
// The corpus is the input because it is what the product actually ships: every
// archetype, every golden fixture. A reader that round-trips a hand-picked
// three proves nothing about the eighth node kind.
class TestLisp {
  // The count of documents in the tree that are Apps today. A new archetype
  // raises it; a drop below it means the corpus shrank or stopped parsing.
  static inline var FLOOR = 25;

  static var pass = 0;
  static var fail = 0;
  static var apps = 0;

  static function main() {
    var docs = collect(["kernel/corpus", "kernel/tests/golden"]);
    if (docs.length == 0) { Sys.println("no documents found"); Sys.exit(1); }

    for (path in docs) roundTrip(path);
    syntax();

    // The floor is the gate's own reach. Every document that is not an App is
    // skipped, so without a stated minimum this test would print green on a
    // tree where nothing parsed at all.
    if (apps < FLOOR) {
      fail++;
      Sys.println('FAIL reach: $apps apps round-tripped, floor $FLOOR');
    }

    Sys.println("");
    Sys.println('lisp: $pass pass, $fail fail, $apps apps of ${docs.length} documents');
    Sys.exit(fail == 0 ? 0 : 1);
  }

  static function roundTrip(path: String) {
    var bytes = try sys.io.File.getContent(path) catch (e: Dynamic) { note(path, "unreadable"); return; };
    var a = switch Parse.parseApp(bytes) {
      case PApp(app): app;
      // A fixture that is meant to be refused is not this gate's business: it
      // never becomes an App, so there is nothing to print.
      case PRefusal(_): return;
    }
    apps++;

    var want = Ser.serializeApp(a);
    var text = try Lisp.print(a) catch (e: Dynamic) { note(path, "print threw: " + e); return; };
    var json = try Lisp.read(text) catch (e: Dynamic) { note(path, "read threw: " + e); return; };
    var got = Canonical.serialize(json);

    if (got == want) { pass++; return; }
    note(path, "bytes differ at " + firstDiff(got, want));
    Sys.println("  want " + slice(want, firstDiff(got, want)));
    Sys.println("  got  " + slice(got, firstDiff(got, want)));
  }

  // The reader's own refusals. Syntax is the only thing it decides, so these
  // are the only negatives it owes; every claim about legality is Parse's and
  // is tested there.
  static function syntax() {
    refuses("unbalanced open", "(app 0 (col ui within");
    refuses("unbalanced close", "(app 0 (col ui within)))");
    refuses("trailing input", "(app 0 (col ui within)) (app 0 (col ui within))");
    refuses("unterminated string", "(app 0 (col ui within (txt a (pos \"a0\") \"hi))");
    refuses("unknown node form", "(app 0 (widget ui within))");
    refuses("child without pos", "(app 0 (col ui within (txt a \"hi\")))");
    refuses("no root", "(app 0)");
  }

  static function refuses(name: String, src: String) {
    var threw = false;
    try Lisp.read(src) catch (e: Dynamic) threw = true;
    if (threw) pass++;
    else { fail++; Sys.println('FAIL syntax/$name: read accepted it'); }
  }

  static function note(path: String, why: String) {
    fail++;
    Sys.println('FAIL $path: $why');
  }

  static function firstDiff(a: String, b: String): Int {
    var n = a.length < b.length ? a.length : b.length;
    for (i in 0...n) if (a.charCodeAt(i) != b.charCodeAt(i)) return i;
    return n;
  }

  static function slice(s: String, at: Int): String {
    var from = at - 30 < 0 ? 0 : at - 30;
    return "..." + s.substr(from, 90);
  }

  static function collect(roots: Array<String>): Array<String> {
    var out = [];
    for (r in roots) walk(r, out);
    out.sort(Canonical.compareUtf8);
    return out;
  }

  static function walk(dir: String, out: Array<String>) {
    if (!sys.FileSystem.exists(dir) || !sys.FileSystem.isDirectory(dir)) return;
    for (name in sys.FileSystem.readDirectory(dir)) {
      var p = dir + "/" + name;
      if (sys.FileSystem.isDirectory(p)) walk(p, out);
      else if (StringTools.endsWith(name, ".json")) out.push(p);
    }
  }
}
