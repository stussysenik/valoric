package tests;

import kernel.emit.Emit;
import kernel.emit.targets.Svelte;
import kernel.ir.Ir;
import kernel.ir.Parse;

// The second target's gate. The walk's claims are TestEmit's and the shared JS
// pack's statements are read in the goldens; the claims here are the ones only
// this stack can make — a cell is a rune, a derived cell is a rune nothing
// assigns to, and a repeater is a keyed block rather than a mapped array.
class TestSvelte {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function golden(n: String): App {
    var path = n == "todos" ? 'kernel/corpus/$n.json' : 'kernel/tests/golden/$n.json';
    return switch Parse.parseApp(sys.io.File.getContent(path)) {
      case PApp(a): a;
      case PRefusal(r): throw 'golden $n refused: ${r.render()}';
    };
  }

  static function emit(n: String): String {
    return Emit.app(golden(n), new Svelte(), new kernel.emit.skins.Inline());
  }

  static function main() {
    if (Sys.args()[0] == "show") {
      Sys.println(emit(Sys.args()[1]));
      return;
    }
    cells();
    derived();
    stable();
    rows();
    registered();
    Sys.println('TestSvelte: $passed passed, $failed failed');
    Sys.exit(failed == 0 ? 0 : 1);
  }

  // One state rune per state cell, named by the cell, in cell-list order. The
  // document's own list is the expectation, so a document with more cells is a
  // stronger test of the same claim and never a second one to write.
  static function cells() {
    for (name in ["counter", "kitchen", "styled", "tip", "todos"]) {
      var a = golden(name);
      var want = [for (c in a.cells) if (c.from == null) c.id];
      var got = declared(emit(name), STATE);
      assert(got.join(",") == want.join(","),
        '$name declared ${got.join(",")}, the document holds ${want.join(",")}');
    }
  }

  static final STATE = ~/^let ([a-zA-Z0-9]+) = \$state\(/;
  static final DERIVED = ~/^let ([a-zA-Z0-9]+) = \$derived\(/;

  static function declared(src: String, re: EReg): Array<String> {
    var out: Array<String> = [];
    for (line in src.split("\n")) if (re.match(StringTools.trim(line))) out.push(re.matched(1));
    return out;
  }

  // A derived cell is the expression itself. Svelte spells the refusal as a
  // value with no statement to change it, so the claim is that the emitted unit
  // holds exactly one line naming the cell on the left of an assignment: its
  // declaration.
  static function derived() {
    var a = golden("tip");
    var src = emit("tip");
    var got = declared(src, DERIVED);
    var want = [for (c in a.cells) if (c.from != null) c.id];
    assert(got.join(",") == want.join(","),
      'tip derived ${got.join(",")}, the document holds ${want.join(",")}');
    assert(want.length > 0, "tip holds no derived cell, so this proves nothing");
    for (id in want) {
      var writes = 0;
      for (line in src.split("\n")) {
        var t = StringTools.trim(line);
        if (StringTools.startsWith(t, '$id = ') || StringTools.startsWith(t, 'let $id = ')) writes++;
      }
      assert(writes == 1, 'derived $id is assigned $writes times, not once');
    }
  }

  // Byte-identical across two emissions in one process. Cross-process stability
  // is the gate's, because a Map's iteration order is fixed within a run.
  static function stable() {
    for (name in ["counter", "kitchen", "styled", "tip", "todos"])
      assert(emit(name) == emit(name), '$name emits different bytes twice');
  }

  // The repeater is a keyed block over the kernel's own key, and the press
  // inside it takes the row it was pressed in.
  static function rows() {
    var src = emit("todos");
    assert(src.indexOf("{#each todos as item (item.key)}") >= 0,
      "todos is not a keyed each block over the kernel's key");
    assert(src.indexOf("onclick={() => on_mark(item)}") >= 0,
      "a row press does not take the row");
    assert(src.indexOf("bind:value={draft}") >= 0,
      "the field is not bound to its cell");
    assert(src.indexOf("<script>") == 0 && src.indexOf("</script>") > 0,
      "the unit has no script block");
  }

  // The registry is the only way in: the picker reads it, the gate reads it, and
  // this target is an entry in it and not a name written anywhere else.
  static function registered() {
    var t = kernel.emit.Registry.find("svelte");
    assert(t != null, "the registry does not hold 'svelte'");
    if (t != null) {
      assert(t.ext() == ".svelte", 'svelte emits ${t.ext()}');
      assert(Std.isOfType(t, Svelte), "the registry's 'svelte' is another class");
    }
  }
}
