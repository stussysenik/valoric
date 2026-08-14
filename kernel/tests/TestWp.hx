package tests;

import kernel.emit.Emit;
import kernel.ir.Ir;

// The WordPress division's gate. The walk's gate (TestEmit) proves every
// constructor reaches a target through the interface; this one proves the
// WordPress target's own claim — that it emits a valid WordPress theme: the
// five template files, the theme header comment, the `:root` token pack the
// inline `var(--...)` references resolve against, and the IR's body mounted
// inside the PHP envelope. The strings are the assertion.
//
// The document is built inline rather than read from a golden: a theme's claim
// is about the files it emits, and an inline app states the authored content
// the "mounted" leg asserts against without depending on a fixture's text.
class TestWp {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    files();
    header();
    tokens();
    mounted();
    stable();
    nav();
    Sys.println('TestWp: $passed passed, $failed failed');
    Sys.exit(failed == 0 ? 0 : 1);
  }

  // The theme is five files, no more and no less, at the paths WordPress
  // requires. A missing `style.css` or `index.php` is a theme WP refuses.
  static function files() {
    var u = emit(doc());
    var paths = [for (x in u) x.path];
    for (p in ["style.css", "functions.php", "header.php", "footer.php", "index.php"])
      assert(paths.indexOf(p) >= 0, 'theme is missing $p — have ${paths.join(",")}');
    assert(u.length == 5, 'theme emits ${u.length} files, not 5');
  }

  // The stylesheet opens with the WordPress theme header — the comment block
  // WP reads to list the theme. Without it the directory is not a theme.
  static function header() {
    var css = bodyOf(emit(doc()), "style.css");
    assert(css.indexOf("Theme Name:") >= 0, "style.css has no Theme Name header");
    assert(css.indexOf("Text Domain: valoric") >= 0, "style.css names no text domain");
    // The header is a comment block *above* the rules, the way WP reads it.
    assert(css.indexOf("Theme Name:") < css.indexOf(":root"),
      "the theme header does not stand above the rules");
  }

  // The `:root` block carries the token pack the inline `var(--space-...)`,
  // `var(--type-...)` and `var(--ink-...)` references resolve against. Read
  // from the repo's token store — the same source the served page embeds — so
  // a token added once reaches both targets.
  static function tokens() {
    var css = bodyOf(emit(doc()), "style.css");
    assert(css.indexOf(":root") >= 0, "style.css emits no :root token block");
    assert(css.indexOf("--space-") >= 0, "the :root block carries no spacing tokens");
    assert(css.indexOf("--type-sans") >= 0, "the :root block carries no type stack");
    assert(css.indexOf("--ink-") >= 0, "the :root block carries no ink ramp");
  }

  // The IR's rendered body is mounted inside the PHP envelope: `index.php`
  // calls `get_header()`/`get_footer()` and the authored content stands
  // between them. A theme that drops the body is a valid theme with nothing
  // on the page.
  static function mounted() {
    var idx = bodyOf(emit(doc()), "index.php");
    assert(idx.indexOf("get_header()") >= 0, "index.php never opens the WP envelope");
    assert(idx.indexOf("get_footer()") >= 0, "index.php never closes the WP envelope");
    // The authored heading reaches the page.
    assert(idx.indexOf("Studio") >= 0, "the IR body is not mounted in index.php");
    // The envelope wraps the body, not the other way around.
    assert(idx.indexOf("get_header()") < idx.indexOf("Studio"),
      "the header is not emitted before the body");
    assert(idx.indexOf("Studio") < idx.indexOf("get_footer()"),
      "the footer is not emitted after the body");
    // The PHP envelope is well-formed: every `<?php` closes.
    var open = idx.split("<?php").length - 1;
    var close = idx.split("?>").length - 1;
    assert(open == close, "index.php has $open opens and $close closes");
  }

  // Byte stability: the same document emits the same theme twice. A theme that
  // drifts between regenerations is a theme a user cannot version.
  static function stable() {
    var a = emit(doc());
    var b = emit(doc());
    var sa = [for (x in a) x.path + "=" + x.body].join("||");
    var sb = [for (x in b) x.path + "=" + x.body].join("||");
    assert(sa == sb, "two emissions of one document differ");
  }

  // A navigation button becomes a link to the page the screen was emitted as —
  // the migration on-ramp's reason to exist. The static emitter draws nothing
  // for a control that does not navigate, so a doc with no screens emits no
  // link; here it has one and the href reaches index.php.
  static function nav() {
    var idx = bodyOf(emit(doc()), "index.php");
    assert(idx.indexOf("href=\"about.html\"") >= 0,
      "the navigation button did not become a link to the other page");
  }

  // --- helpers ----------------------------------------------------------

  // Emit a document through the WordPress target and return its theme units.
  static function emit(a: App): Array<kernel.emit.Target.Unit> {
    var wp = new kernel.emit.targets.Wp();
    var body = Emit.app(a, wp, new kernel.emit.skins.Inline());
    return wp.tree(body);
  }

  static function bodyOf(u: Array<kernel.emit.Target.Unit>, path: String): String {
    for (x in u) if (x.path == path) return x.body;
    return "";
  }

  // A two-screen studio landing: a hero with a heading, a lede and a nav
  // button that opens the "about" screen. The nav leg is what makes this a
  // router and not a single page.
  static function doc(): App {
    return {
      v: 0,
      cells: [{id: "route", ty: TStr, init: VStr("home")}],
      edges: [],
      root: {
        id: "app",
        k: NScreen("route", [
          {id: "home", pos: "a0", k: NStack(DV, Sections, [
            {id: "head", pos: "a0", k: NText("Studio"), role: RHead},
            {id: "lede", pos: "aG", k: NText("Design and software, made in one place."), role: RBody},
            {id: "go", pos: "b0", k: NButton("About", ASet("route", VStr("about")))}
          ])},
          {id: "about", pos: "aG", k: NStack(DV, Sections, [
            {id: "ah", pos: "a0", k: NText("About"), role: RHead}
          ])}
        ])
      }
    };
  }
}
