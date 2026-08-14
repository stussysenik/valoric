package tests;

import kernel.canonical.Canonical;
import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.eval.Eval;
import kernel.eval.Eval.Rt;
import kernel.eval.Site;

// The router. Screens are nodes, the current screen is a cell, navigation is
// the existing set, and a link that leads nowhere is refused before render.
class TestNav {
  static var passed = 0;
  static var failed = 0;

  static function assert(c: Bool, m: String) {
    if (c) passed++;
    else { failed++; Sys.println('FAIL: $m'); }
  }

  // A two-screen document, written by parts so each leg mutates one seat.
  static function doc(?at: String, ?init: String, ?extra: String, ?kids: String): String {
    var a = at == null ? "at" : at;
    var i = init == null ? "list" : init;
    var ks = kids != null ? kids : '[
        {"id":"list","pos":"a0","k":"stack","dir":"v","gap":"within-group","kids":[
          {"id":"go","pos":"a0","k":"button","label":"Card","act":{"a":"set","cell":"$a","to":"card"}}
        ]},
        {"id":"card","pos":"a1","k":"stack","dir":"v","gap":"within-group","kids":[
          {"id":"body","pos":"a0","k":"text","content":"Card"}
        ]}
      ]';
    var cells = '[{"id":"$a","init":"$i","ty":"str"}]';
    if (extra != null) cells = '[{"id":"$a","init":"$i","ty":"str"},$extra]';
    return Canonical.serialize(Canonical.parse('{
      "cells": $cells,
      "edges": [],
      "root": {"id":"root","k":"screen","at":"$a","kids":$ks},
      "v": 0
    }'));
  }

  static function refusal(bytes: String): Null<Refusal> {
    return switch Parse.parseApp(bytes) { case PRefusal(r): r; case PApp(_): null; };
  }

  static function app(bytes: String): App {
    return switch Parse.parseApp(bytes) {
      case PApp(a): a;
      case PRefusal(r): throw 'refused: ${r.render()}';
    };
  }

  static function refuses(bytes: String, gate: Gate, needle: String, what: String) {
    var r = refusal(bytes);
    if (r == null) { failed++; Sys.println('FAIL: $what was accepted'); return; }
    assert(r.gate == gate, '$what: gate is ${r.gate}, wanted $gate — ${r.render()}');
    assert(r.render().indexOf(needle) >= 0, '$what: "$needle" not in "${r.render()}"');
  }

  // --- the document -------------------------------------------------------

  static function shape() {
    var bytes = doc();
    var a = app(bytes);
    assert(Ser.serializeApp(a) == bytes, "a two-screen document does not round-trip");
    assert(a.v == 0, 'schema version moved to ${a.v}');
    var keys = [for (k in Canonical.parse(bytes).oval.keys()) k];
    keys.sort(function(x, y) return Reflect.compare(x, y));
    assert(keys.join(",") == "cells,edges,root,v", 'App keys are ${keys.join(",")}');
    assert(Ir.kindName(a.root.k) == "screen", "the router did not read back as a screen");
  }

  // A screen may be any node kind: the kid is a node, not a special record.
  static function anyKind() {
    var bytes = doc(null, null, null, '[
        {"id":"list","pos":"a0","k":"text","content":"List"},
        {"id":"card","pos":"a1","k":"img","src":"c.png","alt":"Card"}
      ]');
    assert(refusal(bytes) == null, 'a text screen and an image screen were refused');
  }

  // --- gate 1: shape ------------------------------------------------------

  static function gate1() {
    refuses(doc(null, null, null, "[]"), G1Shape, "no screens", "a router with no screens");
    refuses(doc(null, null, null, '[
        {"id":"list","pos":"a0","k":"text","content":"A"},
        {"id":"list","pos":"a1","k":"text","content":"B"}
      ]'), G1Shape, "already declared", "two screens with one name");
    refuses(Canonical.serialize(Canonical.parse('{
      "cells": [{"id":"at","init":"list","ty":"str"}],
      "edges": [],
      "root": {"id":"root","k":"screen","at":"where","kids":[
        {"id":"list","pos":"a0","k":"text","content":"A"}
      ]},
      "v": 0
    }')), G1Shape, 'no cell named "where"', "a router over an undeclared cell");
    refuses(Canonical.serialize(Canonical.parse('{
      "cells": [{"id":"at","init":0,"ty":"int"}],
      "edges": [],
      "root": {"id":"root","k":"screen","at":"at","kids":[
        {"id":"list","pos":"a0","k":"text","content":"A"}
      ]},
      "v": 0
    }')), G1Shape, "a router needs str", "a router over an int cell");
  }

  // --- gate 2: the opening screen, dead links, nesting ---------------------

  static function opening() {
    refuses(doc(null, "home"), G2Graph, "home", "an init naming no screen");
    var rt = Eval.init(app(doc(null, "card")));
    assert(shownIn(Eval.renderView(rt)) == "card", "init card did not open on card");
  }

  static function dead() {
    var link = '[
        {"id":"list","pos":"a0","k":"stack","dir":"v","gap":"within-group","kids":[
          {"id":"go","pos":"a0","k":"button","label":"Go","act":{"a":"set","cell":"at","to":"detail"}}
        ]},
        {"id":"card","pos":"a1","k":"text","content":"Card"}
      ]';
    refuses(doc(null, null, null, link), G2Graph, "detail", "a link to a screen that does not exist");
    var typed = StringTools.replace(link, '"to":"detail"', '"to":2');
    refuses(doc(null, null, null, typed), G2Graph, "screen is named by a str", "a non-string set into a router cell");
  }

  static function nesting() {
    refuses(doc(null, null, null, '[
        {"id":"list","pos":"a0","k":"text","content":"A"},
        {"id":"card","pos":"a1","k":"screen","at":"at","kids":[
          {"id":"deep","pos":"a0","k":"text","content":"B"}
        ]}
      ]'), G2Graph, "inside another router", "a router inside a router");

    refuses(Canonical.serialize(Canonical.parse('{
      "cells": [{"id":"at","init":"list","ty":"str"},
                {"id":"rows","init":{"items":[],"of":"str","t":"list"},"ty":{"of":"str","t":"list"}}],
      "edges": [],
      "root": {"id":"root","k":"each","src":"rows","kids":[
        {"id":"inner","pos":"a0","k":"screen","at":"at","kids":[
          {"id":"list","pos":"a0","k":"text","content":"A"}
        ]}
      ]},
      "v": 0
    }')), G2Graph, "inside a repeater", "a router inside a repeater");
  }

  // --- navigation is the existing set -------------------------------------

  static function press() {
    var rt = Eval.init(app(doc()));
    assert(shownIn(Eval.renderView(rt)) == "list", "the app did not open on list");
    switch Eval.press(rt, "go") {
      case SOk(next):
        assert(shownIn(Eval.renderView(next)) == "card", "the link did not change the screen");
        assert(shownIn(Eval.renderView(rt)) == "list", "the press mutated the state it came from");
      case SCheckout(_): assert(false, 'the link stepped to checkout');
      case SRefusal(r): assert(false, 'the link refused: ${r.render()}');
    }
  }

  // Every screen is indexed, one is rendered: an edge into an offscreen screen
  // is legal and lands when that screen is shown.
  static function offscreen() {
    var bytes = Canonical.serialize(Canonical.parse('{
      "cells": [{"id":"at","init":"list","ty":"str"},{"id":"txt","init":"deep","ty":"str"}],
      "edges": [{"dst":"body","fn":"id-str","slot":"text","src":"txt"}],
      "root": {"id":"root","k":"screen","at":"at","kids":[
        {"id":"list","pos":"a0","k":"stack","dir":"v","gap":"within-group","kids":[
          {"id":"go","pos":"a0","k":"button","label":"Go","act":{"a":"set","cell":"at","to":"card"}}
        ]},
        {"id":"card","pos":"a1","k":"text","content":"Card"}
      ]},
      "v": 0
    }'));
    // "body" is not in the document: an edge to a missing node is still refused.
    refuses(bytes, G2Graph, 'no node named "body"', "an edge to a node no screen holds");

    var live = Canonical.serialize(Canonical.parse('{
      "cells": [{"id":"at","init":"list","ty":"str"},{"id":"txt","init":"deep","ty":"str"}],
      "edges": [{"dst":"body","fn":"id-str","slot":"text","src":"txt"}],
      "root": {"id":"root","k":"screen","at":"at","kids":[
        {"id":"list","pos":"a0","k":"stack","dir":"v","gap":"within-group","kids":[
          {"id":"go","pos":"a0","k":"button","label":"Go","act":{"a":"set","cell":"at","to":"card"}}
        ]},
        {"id":"card","pos":"a1","k":"stack","dir":"v","gap":"within-group","kids":[
          {"id":"body","pos":"a0","k":"text","content":"x"}
        ]}
      ]},
      "v": 0
    }'));
    var rt = Eval.init(app(live));
    assert(Eval.slotVal(rt, "body", SText) == "deep", "the edge into the offscreen screen did not land");
    var shown = Eval.renderView(rt);
    assert(shown.indexOf('"body"') < 0, "a node inside the offscreen screen was rendered");
    switch Eval.press(rt, "go") {
      case SOk(next):
        assert(Eval.renderView(next).indexOf('"body"') > 0, "the screen was shown without its node");
      case SCheckout(_): assert(false, 'the link stepped to checkout');
      case SRefusal(r): assert(false, 'the link refused: ${r.render()}');
    }
  }

  // --- the served site ----------------------------------------------------

  static function pages() {
    var bytes = doc();
    var a = app(bytes);
    var rs = Site.routes(a);
    assert(rs.length == 1, 'one router, found ${rs.length}');
    assert(rs[0].screens.join(",") == "list,card", 'screens are ${rs[0].screens.join(",")}');
    assert(Site.check(a) == null, "a page with a link was refused by the web target");

    var tk = sys.io.File.getContent("ds/tokens.json");
    var one = Eval.renderPage(bytes, tk, null, null, "nav", "list");
    var two = Eval.renderPage(bytes, tk, null, null, "nav", "card");
    assert(one != two, "both screens emitted the same page");
    assert(one.indexOf('href="card.html"') > 0, "the link on list does not resolve to the card page");
    assert(one.indexOf(">Card</a>") > 0, "the link lost its label");
    assert(two.indexOf('id="body"') > 0, "the card page does not hold the card");
    assert(one.indexOf('id="body"') < 0, "the list page drew the offscreen screen");
    assert(Site.routes(app(sys.io.File.getContent("kernel/corpus/board.json"))).length == 0,
      "a router-free document reported a route");
  }

  // A dead control is still a dead control: a button that is not navigation
  // keeps the refusal the web target has always given it.
  static function stillRefused() {
    var bytes = doc(null, null, '{"id":"n","init":0,"ty":"int"}', '[
        {"id":"list","pos":"a0","k":"button","label":"Add","act":{"a":"incr","cell":"n"}},
        {"id":"card","pos":"a1","k":"text","content":"Card"}
      ]');
    assert(Site.check(app(bytes)) != null, "the web target served a button that does nothing");
  }

  // The current screen is a cell, so a state written out and read back opens
  // where it was left — no wire field, no snapshot rule.
  static function fold() {
    var rt = Eval.init(app(doc()));
    switch Eval.press(rt, "go") {
      case SOk(next):
        var out = Ser.serializeApp(withCells(next));
        var back = Eval.init(app(out));
        assert(shownIn(Eval.renderView(back)) == "card", "the reopened app did not open on card");
      case SCheckout(_): assert(false, 'the link stepped to checkout');
      case SRefusal(r): assert(false, 'the link refused: ${r.render()}');
    }
  }

  // The document with its cells at their current values — what a stored state
  // is. Ir owns the copy, so this writes back inits and nothing else.
  static function withCells(rt: Rt): App {
    var a = Ir.copyApp(rt.app);
    for (c in a.cells) {
      var v = Eval.cellVal(rt, c.id);
      if (v != null) c.init = v;
    }
    return a;
  }

  // The router's own element names the screen it drew; the view carries one.
  static function shownIn(view: String): String {
    var o = Canonical.parse(view).oval;
    var kids = o.get("kids");
    if (kids == null || kids.aval.length == 0) return "";
    return kids.aval[0].oval.get("id").sval;
  }

  static function main() {
    shape();
    anyKind();
    gate1();
    opening();
    dead();
    nesting();
    press();
    offscreen();
    pages();
    stillRefused();
    fold();
    Sys.println('TestNav: $passed passed, $failed failed');
    if (failed > 0) Sys.exit(1);
  }
}
