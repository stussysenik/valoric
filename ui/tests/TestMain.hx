package ui.tests;

import kernel.canonical.JsonValue;
import kernel.eval.Eval;
import kernel.ir.Ir;
import kernel.ir.Ser;
import ui.Edit;
import ui.Hist.Doc;
import ui.Main;
import ui.Project;

// The entry point's document source. Everything below the browser: what the
// ledger hands back, what an absent ledger opens, and what the bytes stored on
// the way out are. The one link this cannot reach is the storage call itself,
// which needs a window.
class TestMain {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static final VW = 960;
  static final VH = 600;

  static function main() {
    emptyLedger();
    drawn();
    reload();
    stored();
    refused();
    named();
    Sys.println('TestMain: $passed passed, $failed failed');
    if (failed > 0) Sys.exit(1);
  }

  // A ledger holding nothing opens a document with nothing placed in it — and
  // the empty document is one the kernel's two gates admit, since it comes
  // back through the same parse every other document does.
  static function emptyLedger() {
    switch Main.open(null) {
      case PRefusal(r): assert(false, 'an empty ledger was refused: ${r.render()}');
      case PApp(a):
        assert(a.cells.length == 0, "the empty document names a cell");
        assert(a.edges.length == 0, "the empty document names an edge");
        assert(placed(a) == 0, 'the empty document holds ${placed(a)} parts');
        assert(Main.open("").match(PApp(_)), "an empty ledger string is not the empty document");
    }
  }

  // The empty document draws: both surfaces project a frame from it, and
  // neither offers anything to pick. An opening state that throws is the same
  // defect as one that refuses.
  static function drawn() {
    var doc = unwrap(Main.open(null));
    if (doc == null) { assert(false, "the empty ledger opened no document"); return; }
    var rt = Eval.init(doc);
    var m = Project.stub();
    var art = Project.project(rt, null, VW, VH, m);
    var gph = Project.graph(rt, null, VW, VH, m);
    assert(art.frame != null, "the empty document projects no artboard");
    // The one thing on the artboard is the frame itself, which is what a part
    // is placed into — so the empty document is not a surface with nothing to
    // press. Nothing stands on the graph: a frame holding no part is no flow.
    assert(art.hits.length == 1, 'the empty artboard offers ${art.hits.length} hits');
    assert((art.hits[0].id : String) == "root", "the empty artboard's one hit is not the frame");
    assert(gph.frame != null, "the empty document projects no graph");
    assert(gph.hits.length == 0, 'the empty graph offers ${gph.hits.length} hits');
  }

  // A part placed into the empty document and put back through the bytes the
  // ledger stores is the same document — the reload path, minus the window.
  static function reload() {
    var doc = unwrap(Main.open(null));
    var grown = doc == null ? null : Edit.place(doc, null, "txt", NText("0"));
    assert(grown != null, "a part cannot be placed into the empty document");
    if (grown == null) return;
    assert(placed(grown) == 1, 'one part placed reads ${placed(grown)}');

    var back = unwrap(Main.open(Ser.serializeApp(grown)));
    assert(back != null, "the stored document did not reopen");
    if (back == null) return;
    assert(Ser.serializeApp(back) == Ser.serializeApp(grown),
      "the reopened document is not the one that was stored");
    assert(placed(back) == 1, 'the reopened document holds ${placed(back)} parts');
  }

  // The bytes that get stored come off the ledger's own folded state, not off
  // a second copy of the document.
  static function stored() {
    var doc = unwrap(Main.open(null));
    var grown = doc == null ? null : Edit.place(doc, null, "txt", NText("0"));
    if (grown == null) { assert(false, "no document to store"); return; }
    var rt = Eval.init(grown);
    assert(Main.head(Doc.snap(rt)) == Ser.serializeApp(grown),
      "the stored bytes are not the ledger's document");
    assert(Main.head(null) == null, "a state that is not there yielded bytes");
    assert(Main.head(JsonValue.objectV(new Map<String, JsonValue>())) == null,
      "a ledger naming no document yielded bytes");
  }

  // A ledger that disagrees with the grammar is refused, not drawn.
  static function refused() {
    assert(Main.open("{").match(PRefusal(_)), "bytes that are not a document were drawn");
    assert(Main.open('{"v":0,"cells":[],"edges":[],"root":{"id":"a","k":"nope"}}')
      .match(PRefusal(_)), "a kind the grammar cannot hold was drawn");
  }

  // The name stands in the title row, so it obeys the chrome string law: a
  // noun, and nothing about what the document does not yet hold.
  static function named() {
    var n = Main.name();
    assert(n.length > 0 && n.length <= 32, 'the name is ${n.length} characters');
    assert(~/^[A-Z][a-z]+$/.match(n), 'the name is not one noun: $n');
  }

  static function unwrap(p: Parsed): Null<App> {
    return switch p { case PApp(a): a; case PRefusal(_): null; };
  }

  // Parts placed in the document. The root is the document's own frame and is
  // not one of them.
  static function placed(a: App): Int {
    return Project.order(a).length - 1;
  }
}
