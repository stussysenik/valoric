package tests;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.eval.Eval;
import kernel.eval.Site;

class TestCorpus {
  // The page count each document is expected to emit. A number written here is
  // the claim; the walk above is the proof.
  static function want(name: String): Int {
    return switch name {
      case "menu": 3;
      case "feed": 2;
      case "stock": 2;
      case "commerce": 2;
      case _: 1;
    }
  }

  static function main() {
    // One home for the list, and it is the directory: `tests.Parity.corpus()`.
    // This suite, `tests.Emitted` and the parity golden read the same call, so
    // a document dropped into kernel/corpus/ is round-tripped, evaluated and
    // page-counted here without a line moving.
    var docs = Parity.corpus();
    var passed = 0;
    var failed = 0;
    var representable = 0;
    for (name in docs) {
      var path = 'kernel/corpus/$name.json';
      if (!sys.FileSystem.exists(path)) {
        Sys.println('MISS $name: $path not found');
        failed++;
        continue;
      }
      var bytes = sys.io.File.getContent(path);
      var result = Parse.parseApp(bytes);
      switch result {
        case PApp(app):
          var round = Ser.serializeApp(app);
          if (round != bytes) {
            Sys.println('FAIL $name: round-trip differs ($name.json ${bytes.length}b vs ${round.length}b)');
            failed++;
            continue;
          }
          var rt = Eval.init(app);
          representable++;
          // One page per screen; a document with no router keeps its one page.
          var pages = 0;
          for (r in Site.routes(app)) pages += r.screens.length;
          if (pages == 0) pages = 1;
          if (pages != want(name)) {
            Sys.println('FAIL $name: $pages pages, wanted ${want(name)}');
            failed++;
            continue;
          }
          Sys.println('$name: $pages page(s)');
          passed++;
        case PRefusal(r):
          // A corpus document the grammar refuses is a failure of the document,
          // not a pass with a note. Counting it green made the suite report 21/0
          // over a refused file.
          Sys.println('RFD $name: ${r.render()}');
          failed++;
      }
    }
    Sys.println('corpus: $representable/${docs.length} representable');
    Sys.println('$passed passed, $failed failed');
    if (failed > 0) Sys.exit(1);
  }
}
