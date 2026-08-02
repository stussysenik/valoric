package tests;

import kernel.emit.Emit;
import kernel.emit.targets.Vue;
import kernel.ir.Ir;
import kernel.ir.Parse;

// The third target's gate, and the one that states why its state shape is what
// it is. The walk renders a cell read once and the same string lands in the
// script and in the template, so the read seat has to be uniform across the two
// halves of the file — the property a ref cannot satisfy, asserted here on both
// halves rather than argued in a comment.
class TestVue {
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
    return Emit.app(golden(n), new Vue(), new kernel.emit.skins.Inline());
  }

  static function main() {
    if (Sys.args()[0] == "show") {
      Sys.println(emit(Sys.args()[1]));
      return;
    }
    cells();
    derived();
    uniform();
    stable();
    rows();
    registered();
    Sys.println('TestVue: $passed passed, $failed failed');
    Sys.exit(failed == 0 ? 0 : 1);
  }

  // One field per state cell, named by the cell, in cell-list order — the same
  // claim the other targets make about their own state units, read off the one
  // reactive record this stack declares.
  static function cells() {
    for (name in ["counter", "kitchen", "styled", "tip", "todos"]) {
      var a = golden(name);
      var src = emit(name);
      var want = [for (c in a.cells) if (c.from == null) c.id];
      var got = [for (f in fields(src)) if (f.indexOf("computed(") < 0) f.split(":")[0]];
      assert(got.join(",") == want.join(","),
        '$name declared ${got.join(",")}, the document holds ${want.join(",")}');
    }
  }

  // The record's field lines: everything between the reactive literal's braces.
  static function fields(src: String): Array<String> {
    var out: Array<String> = [];
    var open = false;
    for (line in src.split("\n")) {
      var t = StringTools.trim(line);
      if (t == "});") open = false;
      if (open) out.push(t);
      if (StringTools.endsWith(t, "= reactive({")) open = true;
    }
    return out;
  }

  // A derived cell is a computed field: readonly by construction, so the write
  // the evaluator refuses is a write the runtime refuses too. The claim is that
  // every derived cell is computed and no other field is.
  static function derived() {
    var a = golden("tip");
    var want = [for (c in a.cells) if (c.from != null) c.id];
    var got = [for (f in fields(emit("tip"))) if (f.indexOf("computed(") >= 0) f.split(":")[0]];
    assert(got.join(",") == want.join(","),
      'tip computed ${got.join(",")}, the document holds ${want.join(",")}');
    assert(want.length > 0, "tip holds no derived cell, so this proves nothing");
  }

  // The read seat is one string in both halves of the file. A ref would read
  // `count.value` in the script and `count` in the template; the walk emits one
  // string for both, so a ref is unemittable under this contract and `.value`
  // appearing anywhere is that mistake arriving.
  static function uniform() {
    for (name in ["counter", "tip", "todos"]) {
      var src = emit(name);
      var cut = src.indexOf("<template>");
      assert(cut > 0, '$name emitted no template');
      var script = src.substring(0, cut);
      var view = src.substring(cut);
      var a = golden(name);
      var shared = 0;
      for (c in a.cells) {
        var seat = "state." + c.id;
        if (script.indexOf(seat) >= 0 && view.indexOf(seat) >= 0) shared++;
      }
      assert(shared > 0, '$name shares no cell between its script and its template');
      assert(src.indexOf(".value") < 0, '$name emitted a ref read the template cannot unwrap');
    }
  }

  // Byte-identical across two emissions in one process. Cross-process stability
  // is the gate's, because a Map's iteration order is fixed within a run.
  static function stable() {
    for (name in ["counter", "kitchen", "styled", "tip", "todos"])
      assert(emit(name) == emit(name), '$name emits different bytes twice');
  }

  // The repeater repeats the row's own box, keyed by the kernel's key, and the
  // press inside it takes the row it was pressed in.
  static function rows() {
    var src = emit("todos");
    assert(src.indexOf('v-for="item in state.todos" :key="item.key"') >= 0,
      "todos is not a keyed repeat over the kernel's key");
    assert(src.indexOf('@click="on_mark(item)"') >= 0, "a row press does not take the row");
    assert(src.indexOf('v-model="state.draft"') >= 0, "the field is not bound to its cell");
    assert(src.indexOf("<script setup>") == 0, "the unit has no setup script");
  }

  // The registry is the only way in: the picker reads it, the gate reads it, and
  // this target is an entry in it and not a name written anywhere else.
  static function registered() {
    var t = kernel.emit.Registry.find("vue");
    assert(t != null, "the registry does not hold 'vue'");
    if (t != null) {
      assert(t.ext() == ".vue", 'vue emits ${t.ext()}');
      assert(Std.isOfType(t, Vue), "the registry's 'vue' is another class");
    }
  }
}
