package tests;

import kernel.emit.Emit;
import kernel.emit.Target.Unit;
import kernel.emit.targets.Next;
import kernel.emit.targets.React;
import kernel.ir.Ir;
import kernel.ir.Parse;

// The first project target's gate. Every element and action claim belongs to
// TestReact and is not restated here: the one claim this file makes about
// rendering is that there is nothing to restate — the route file is React's
// unit, byte for byte, under the directive. What is this target's own is the
// tree: the paths the framework loads, the manifest that installs it, and the
// property that a target cannot write outside the project root.
class TestNext {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  // The fixture's document set, so a claim below is made about every document
  // the goldens hold and not about the one that was convenient.
  static final DOCS = ["counter", "kitchen", "styled", "tip", "todos"];

  static function golden(n: String): App {
    var path = n == "todos" ? 'kernel/corpus/$n.json' : 'kernel/tests/golden/$n.json';
    return switch Parse.parseApp(sys.io.File.getContent(path)) {
      case PApp(a): a;
      case PRefusal(r): throw 'golden $n refused: ${r.render()}';
    };
  }

  static function project(n: String): Array<Unit> {
    var t = new Next();
    return t.tree(Emit.app(golden(n), t, new kernel.emit.skins.Inline()));
  }

  static function at(p: Array<Unit>, path: String): Null<String> {
    for (u in p) if (u.path == path) return u.body;
    return null;
  }

  static function main() {
    if (Sys.args()[0] == "show") {
      for (u in project(Sys.args()[1])) Sys.println('=== ${u.path} ===\n${u.body}');
      return;
    }
    layout();
    route();
    delegates();
    manifest();
    contained();
    registered();
    Sys.println('TestNext: $passed passed, $failed failed');
    Sys.exit(failed == 0 ? 0 : 1);
  }

  // The paths the framework loads. app/page is the route, app/layout is
  // required by the build, package.json is required by the install — three
  // files, and a fourth would be one this target could not defend.
  static function layout() {
    for (n in DOCS) {
      var p = project(n);
      assert(p.length == 3, '$n: the project holds ${p.length} files');
      assert(at(p, "app/page.jsx") != null, '$n: no route file at app/page.jsx');
      assert(at(p, "app/layout.jsx") != null, '$n: no root layout at app/layout.jsx');
      assert(at(p, "package.json") != null, '$n: no manifest');
    }
    var root = at(project("counter"), "app/layout.jsx");
    assert(root.indexOf("<html lang=\"en\">") != -1, "the root layout draws no html element");
    assert(root.indexOf("<body>{children}</body>") != -1, "the root layout mounts no children");
    assert(root.indexOf("export default function") != -1, "the root layout is not a default export");
  }

  // The directive is a statement, and a statement before it makes it prose the
  // bundler ignores — so its position is the claim, not its presence.
  static function route() {
    for (n in DOCS) {
      var page = at(project(n), "app/page.jsx");
      var lines = page.split("\n");
      assert(lines[0] == '"use client";', '$n: the route file opens with ${lines[0]}');
      assert(lines[1] == "", '$n: the directive is not a line of its own');
      assert(page.indexOf("export default function App()") != -1,
             '$n: the route exports no component');
    }
  }

  // Delegation, read at the output: strip the directive and the route file is
  // React's unit byte for byte. A rendering written twice would show here as a
  // difference, whichever of the two was edited.
  static function delegates() {
    var r = new React();
    for (n in DOCS) {
      var page = at(project(n), "app/page.jsx");
      var lead = '"use client";\n\n';
      assert(page.substr(0, lead.length) == lead, '$n: the route file carries no directive');
      assert(page.substr(lead.length) == Emit.app(golden(n), r, new kernel.emit.skins.Inline()),
             '$n: the route file is not the React unit');
    }
  }

  // The manifest is data, so it is read as data: a string check would pass on a
  // file no package manager can parse.
  static function manifest() {
    var m: Dynamic = haxe.Json.parse(at(project("counter"), "package.json"));
    var deps = Reflect.field(m, "dependencies");
    for (d in ["next", "react", "react-dom"])
      assert(Reflect.field(deps, d) != null, 'the manifest names no $d dependency');
    assert(Reflect.field(Reflect.field(m, "scripts"), "dev") == "next dev",
           "the manifest has no dev script");
    assert(Reflect.field(m, "private") == true, "an emitted project is not private");
    // Every document emits the same manifest and the same layout: they are the
    // framework's floor, not a rendering of the creation.
    assert(at(project("todos"), "package.json") == at(project("counter"), "package.json"),
           "the manifest varies by document");
  }

  // A path is relative to the project root and cannot leave it. Asserted over
  // every registered target, because the day one writes an absolute path the
  // fixture would write outside the golden tree.
  static function contained() {
    for (t in kernel.emit.Registry.registry())
      for (u in t.tree("")) {
        assert(u.path.charAt(0) != "/", '${t.name()}: ${u.path} is absolute');
        assert(u.path.indexOf("..") == -1, '${t.name()}: ${u.path} climbs out of the project');
        assert(u.path.indexOf("\\") == -1, '${t.name()}: ${u.path} is not spelled with "/"');
        assert(u.path != "", '${t.name()}: a unit has no path');
      }
  }

  static function registered() {
    var t = kernel.emit.Registry.find("next");
    assert(t != null, "the registry does not hold next");
    assert(t.ext() == ".jsx", "the route file is not jsx");
    // The picker's order is the registry's, and this target is React's project
    // form: it is offered beside it, not at the end of the list.
    var names = [for (x in kernel.emit.Registry.registry()) x.name()];
    assert(names.indexOf("next") == names.indexOf("react") + 1,
           'next is not offered beside react: ${names.join(",")}');
  }
}
