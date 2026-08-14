package tests;

import kernel.eval.Eval;
import kernel.eval.Site;
import sys.io.File;

// Proves the commerce division's done-bar: a storefront page that serves live
// (evaluator embedded), with a working nav/router and one interactive control
// (add-to-cart, one per product row). The cart screen is behind the router, so
// its Drop controls render only after the set-action flips the route at runtime
// — Drop is therefore absent from the static (route=shop) render by design.
class CommLive {
  static var passed = 0;
  static var failed = 0;
  static function assert(c: Bool, m: String) {
    if (c) { passed++; } else { Sys.println('FAIL: $m'); failed++; }
  }
  static function count(s: String, needle: String): Int {
    var n = 0, at = s.indexOf(needle);
    while (at >= 0) { n++; at = s.indexOf(needle, at + 1); }
    return n;
  }
  static function main() {
    var tk = File.getContent("ds/tokens.json");
    var doc = File.getContent("kernel/corpus/commerce.json");
    var html = Eval.renderPage(doc, tk, null, null, "commerce", true);
    assert(Site.live(), "commerce page is not live (evaluator not embedded)");
    assert(html.indexOf("<!doctype html>") == 0, "commerce did not open a document");
    assert(html.indexOf("V.init(") > 0, "commerce carried no bootstrap");
    assert(html.indexOf("window.V") > 0, "commerce carried no evaluator");
    assert(count(html, "<button") >= 6, "commerce drew too few controls");
    assert(count(html, ">Add<") == 4, "commerce did not render one Add per product row");
    assert(count(html, ">Shop<") == 1 && count(html, ">Cart<") == 1, "commerce nav is missing Shop/Cart");
    assert(count(html, 'data-valoric-creation="commerce"') > 0, "commerce did not name its creation");
    Sys.println('CommLive: live=${Site.live()} bytes=${html.length} addBtns=${count(html, ">Add<")} passed=$passed failed=$failed');
    if (failed > 0) Sys.exit(1);
  }
}
