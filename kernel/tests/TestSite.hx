package tests;

import kernel.eval.Eval;

// The web target's gate. Every claim the seam makes is checked against bytes:
// the same state renders the same page, a mode pack moves tokens and nothing
// else, a language moves text and nothing else, a control is refused rather
// than drawn, and no string reaches the page unescaped.
class TestSite {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function tokens(): String return sys.io.File.getContent("ds/tokens.json");
  static function doc(n: String): String return sys.io.File.getContent('kernel/corpus/$n.json');
  static function mode(n: String): String return sys.io.File.getContent('ds/modes/$n.json');
  static function lang(n: String): String return sys.io.File.getContent('kernel/corpus/lang/$n.json');

  // The document minus its token block: everything the page says that is not
  // a colour or a size. Two pages equal here differ only in their pack.
  static function body(html: String): String {
    var at = html.indexOf("<body>");
    return at < 0 ? html : html.substr(at);
  }

  static function main() {
    var tk = tokens();

    // Deterministic: the seam is pure, so a second call is byte-identical.
    var a = Eval.renderPage(doc("field"), tk, null, null, "field");
    var b = Eval.renderPage(doc("field"), tk, null, null, "field");
    assert(a == b, "renderPage is not deterministic");

    // Servable: the editorial corpus renders as a document, not a refusal.
    assert(a.indexOf("<!doctype html>") == 0, "field does not open a document");
    assert(a.indexOf('data-valoric-creation="field"') > 0, "field does not name its creation");
    assert(a.indexOf("Blue Red and Purple") > 0, "field lost its wordmark");
    assert(Eval.renderPage(doc("brand"), tk, null, null, "brand").indexOf("STUDIO") > 0,
      "brand lost the upper-cased row its edge derives");

    // Refused: a control has no runtime in a served page, so the document
    // comes back as the refusal naming the node — never as dead chrome.
    var no = Eval.renderPage(doc("todos"), tk, null, null, "todos");
    assert(no.indexOf("cannot be a input") > 0, "a document with an input was served anyway");
    assert(no.indexOf("<button") < 0, "a refused page still drew a control");
    assert(no.indexOf('data-valoric-creation="todos"') > 0, "a refusal does not name its creation");

    // The runtime page (D86): asking for one is not enough — the build must
    // carry the evaluator as resource bytes. Both branches are proven, because
    // which one runs is a property of the build, not of the document.
    var run = Eval.renderPage(doc("todos"), tk, null, null, "todos", true);
    if (kernel.eval.Site.live()) {
      assert(run.indexOf("<button") > 0, "a runtime page drew no control");
      assert(run.indexOf("<input") > 0, "a runtime page drew no input");
      assert(run.indexOf("V.init(") > 0, "a runtime page carried no bootstrap");
      assert(run.indexOf("window.V") > 0, "a runtime page carried no evaluator");
      assert(run.indexOf("cannot be a input") < 0, "a runtime page refused its own control");
      assert(run.indexOf('id="valoric-status"') > 0, "a runtime page carried no refusal strip");
      // The bootstrap holds the document as one JS string literal, so nothing
      // in the text it carries can close the tag around it.
      assert(count(run, "</script>") == 2, "the bootstrapped document broke out of its script tag");
    } else {
      assert(run == no, "a build with no evaluator served a control anyway");
    }

    // Refused before drawn: a document that fails the kernel's own gates is
    // served as that refusal too, through the same seam.
    assert(Eval.renderPage("{", tk, null, null, "x").indexOf("<p style=\"color:var(--semantic-refusal)\"") > 0,
      "unparseable bytes did not render as a refusal");

    // Fit: the page is a page on a phone as well as on a desk. Each claim
    // below was red against the emitter that shipped task 5.
    var cg = Eval.renderPage(doc("cargo"), tk, null, null, "cargo");
    assert(a.indexOf('name="viewport"') > 0 && no.indexOf('name="viewport"') > 0,
      "a served page is laid out at 980px and scaled down");
    // A column count that rides inline outranks every rule, so it could never
    // narrow. It rides on the class, and the class collapses twice.
    assert(cg.indexOf("grid-template-columns") < 0 || cg.indexOf('style="grid-template-columns') < 0,
      "a grid declared its columns inline, where no query can reach them");
    assert(cg.indexOf('class="g3"') > 0, "a grid does not name its column count");
    assert(count(cg, "@media (max-width:") == 2, "the column count does not collapse at both widths");
    // A measure is a column; a column sits in its page rather than at its edge.
    assert(line(cg, "lede").indexOf("margin-inline:auto") > 0,
      "a measure-limited paragraph flushes to the start edge");
    assert(line(cg, "a-img").indexOf("margin-inline:auto") < 0,
      "measure:full centred a box that names no column");
    // An image is a block that fits its column, not an inline replaced element
    // sitting on a text baseline at its intrinsic width.
    assert(cg.indexOf("img{display:block;width:100%;height:auto}") > 0,
      "an image does not fit the column it is placed in");
    // An image carries its own description, and both attribute values go
    // through the same escape every other string on the page does.
    assert(cg.indexOf('<img id="a-img"') > 0 && cg.indexOf(' alt="') > 0,
      "an image reached the page without src and alt attributes");
    var quoted = StringTools.replace(doc("cargo"), '"alt":"', '"alt":"<b>\\"');
    var qp = Eval.renderPage(quoted, tk, null, null, "cargo");
    assert(qp.indexOf('alt="<b>') < 0 && qp.indexOf("&lt;b&gt;&quot;") > 0,
      "an image description reached the page unescaped");
    // A row wraps rather than pushing the page sideways.
    assert(line(a, "fields").indexOf("flex-wrap:wrap") > 0, "a row overflows its page");
    assert(line(a, "site").indexOf("flex-wrap") < 0, "a column was given a wrap it cannot use");

    // Chrome tokens are the workbench's. A served creation wears the
    // document's own spacing, never the tool's margin.
    assert(body(cg).indexOf("--wb-") < 0 && cg.indexOf("padding:var(--wb-margin-page)") < 0,
      "a served page wears a workbench token");

    // A mode pack moves tokens only. Same document, same language, different
    // pack: the body must not shift by a byte. The packs are achromatic, so
    // what separates them is metric — radius, stroke, space, measure, track.
    var modes = ["essential", "brutal", "clay", "editorial"];
    var sheet: Array<String> = [];
    for (m in modes) {
      var p = Eval.renderPage(doc("field"), tk, mode(m), null, "field");
      assert(body(p) == body(a), 'mode $m changed the document, not only the pack');
      assert(p != a, 'mode $m changed nothing');
      sheet.push(p);
    }
    // Four packs are four designs, not one: no pack renders the sheet another
    // pack renders. This is the claim a weakened check would pass without.
    for (i in 0...modes.length) for (j in (i + 1)...modes.length)
      assert(sheet[i] != sheet[j], 'modes ${modes[i]} and ${modes[j]} render the same sheet');
    // ... and a pack moves the token it names, without dropping its neighbours.
    // clay names radius alone, so the stroke beside it must survive untouched.
    var cl = sheet[modes.indexOf("clay")];
    assert(cl.indexOf("--radius-l: 16px") > 0, "clay did not move the token it names");
    assert(cl.indexOf("--stroke-thin: 2px") > 0, "clay dropped a token it does not name");
    // brutal names radius and stroke both, and moves both; it names no space.
    var br = sheet[modes.indexOf("brutal")];
    assert(br.indexOf("--radius-l: 0px") > 0 && br.indexOf("--stroke-thin: 3px") > 0,
      "brutal did not move both tokens it names");
    assert(br.indexOf("--space-page: 64px") > 0, "brutal dropped a token it does not name");

    // A language moves text only. The pack keys authored nodes, so structure,
    // ids and style survive it; the writing direction rides on the root.
    var ar = Eval.renderPage(doc("field"), tk, null, lang("ar"), "field");
    assert(ar.indexOf('<html lang="ar" dir="rtl"') > 0, "the language pack did not set direction");
    // The authored node is translated; the row below it, whose text is a
    // ledger field, still reads the English it holds. That is the boundary:
    // a pack rewrites what the document says, never what it stores.
    assert(line(ar, "wordmark").indexOf("Blue Red and Purple") < 0,
      "an authored string survived translation");
    assert(ar.indexOf('id="wordmark"') > 0, "translation moved a node id");
    assert(count(ar, "<p ") == count(a, "<p "), "translation changed how many things are said");
    // Row text is data in the ledger, not chrome: a pack does not touch it.
    assert(ar.indexOf("Long Format") > 0, "a language pack rewrote ledger data");

    // Partial packs render: a node the pack does not name keeps its string.
    var half = Eval.renderPage(doc("field"), tk, null, '{"code":"es","txt":{"works":"Obras"}}', "field");
    assert(half.indexOf("Obras") > 0 && half.indexOf("A field of colour") > 0,
      "a partial language pack did not fall through to the document");

    // Every id in a served page is unique, including inside a repeater.
    assert(unique(a), "field emitted the same id twice");
    assert(unique(Eval.renderPage(doc("brand"), tk, null, null, "brand")), "brand emitted the same id twice");

    // Nothing reaches the page unescaped, in text or in an attribute.
    assert(Eval.renderPage(doc("field"), tk, null,
      '{"code":"en","txt":{"works":"<script>x</script>"}}', "field").indexOf("<script>") < 0,
      "a language pack injected markup");
    assert(Eval.renderPage(doc("field"), tk, null, null, '"><script>x</script>')
      .indexOf("<script>") < 0, "a creation name injected markup");

    // The seam's own bytes, printed so the gate can compare one target's run
    // against another's. Same state in, same page out, whichever compiler.
    Sys.println('field page: ${a.length} bytes, sum ${sum(a)}');
    Sys.println('TestSite: $passed passed, $failed failed');
    if (failed > 0) Sys.exit(1);
  }

  // The one emitted element carrying an id, so a claim can be made about a
  // node rather than about the whole page.
  static function line(html: String, id: String): String {
    var at = html.indexOf('id="$id"');
    if (at < 0) return "";
    var end = html.indexOf("\n", at);
    return html.substring(at, end < 0 ? html.length : end);
  }

  // A checksum over code points: enough to catch a target that renders the
  // same length with different bytes.
  static function sum(s: String): Int {
    var t = 0;
    for (i in 0...s.length) t = (t * 31 + s.charCodeAt(i)) % 1000000007;
    return t;
  }

  static function count(s: String, needle: String): Int {
    var n = 0;
    var at = s.indexOf(needle);
    while (at >= 0) { n++; at = s.indexOf(needle, at + 1); }
    return n;
  }

  static function unique(html: String): Bool {
    var seen = new Map<String, Bool>();
    var at = html.indexOf('id="');
    while (at >= 0) {
      var end = html.indexOf('"', at + 4);
      var id = html.substring(at + 4, end);
      if (seen.exists(id)) { Sys.println('  repeated id: $id'); return false; }
      seen.set(id, true);
      at = html.indexOf('id="', end);
    }
    return true;
  }
}
