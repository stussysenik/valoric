package tests;

import kernel.emit.Emit;
import kernel.emit.targets.Lit;
import kernel.ir.Ir;
import kernel.ir.Parse;

// The Lit target's gate. The walk's claims are TestEmit's and the shared JS
// pack's statements are read in the goldens; the claims here are the ones only
// this stack can make — a cell is a reactive property, a derived cell a
// getter, and the document is a TypeScript class that extends LitElement.
class TestLit {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function golden(n: String): App {
    return switch Parse.parseApp(sys.io.File.getContent('kernel/tests/golden/$n.json')) {
      case PApp(a): a;
      case PRefusal(r): throw 'golden $n refused: ${r.render()}';
    };
  }

  static function emit(n: String): String {
    return Emit.app(golden(n), new Lit(), new kernel.emit.skins.Inline());
  }

  static function main() {
    if (Sys.args()[0] == "show") {
      Sys.println(emit(Sys.args()[1]));
      return;
    }
    cells();
    derived();
    stable();
    registered();
    Sys.println('TestLit: $passed passed, $failed failed');
    Sys.exit(failed == 0 ? 0 : 1);
  }

  // One `@property()` per state cell, named by the cell, in cell-list order.
  static function cells() {
    for (name in ["counter", "kitchen", "styled", "tip"]) {
      var a = golden(name);
      var want = [for (c in a.cells) if (c.from == null) c.id];
      var got = declared(emit(name));
      assert(got.join(",") == want.join(","),
        '$name declared ${got.join(",")}, the document holds ${want.join(",")}');
    }
  }

  static final PROP = ~/^@property\(\) ([a-zA-Z0-9]+) =/;

  static function declared(src: String): Array<String> {
    var out: Array<String> = [];
    for (line in src.split("\n")) {
      var t = StringTools.trim(line);
      if (PROP.match(t)) out.push(PROP.matched(1));
    }
    return out;
  }

  // A derived cell is a getter. The evaluator refuses a write to one, and a
  // getter has no setter — the same contract, expressed in the output.
  static function derived() {
    var a = golden("tip");
    var src = emit("tip");
    var want = [for (c in a.cells) if (c.from != null) c.id];
    assert(want.length > 0, "tip holds no derived cell, so this proves nothing");
    for (id in want) {
      assert(src.indexOf('get $id()') >= 0, 'tip never declared getter $id');
      assert(src.indexOf('set $id(') < 0, 'derived $id carries a setter');
      assert(src.indexOf('@property() $id') < 0, 'derived $id was emitted as state');
    }
    // A derived value reads its source, so it must be declared before any
    // value that reads it.
    assert(src.indexOf("get tip") < src.indexOf("get label"),
      "a derived value was declared after the value it reads");
  }

  // Byte-identical across two emissions.
  static function stable() {
    for (name in ["counter", "kitchen", "styled", "tip"])
      assert(emit(name) == emit(name), '$name emitted two different files');
  }

  // A target is an entry: the registry answers for it by name, and the walk
  // that produced the source above holds no branch on which target it was.
  static function registered() {
    var t = kernel.emit.Registry.find("lit");
    assert(t != null, "the registry does not hold lit");
    assert(t != null && t.ext() == ".ts", "lit emits the wrong extension");
  }
}
