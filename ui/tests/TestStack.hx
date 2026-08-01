package ui.tests;

import ui.Shell;

// The stack picker is a derivation, not a list. Every claim here is read twice
// — once from the emitter's registry, once from the surface — and the two reads
// must agree, so a target added under kernel/emit/targets is offered by the
// chrome without this file, Shell.hx or the command table being edited.
//
// The list this main prints is what the gate mutates the registry against: with
// an entry removed the assertions still pass and the printed line is shorter,
// which is the whole property the picker exists to hold.
class TestStack {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    Sys.println("stacks: " + Shell.stacks().join(" "));

    order();
    held();
    spoken();
    offered();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // The offered values are the registry names, in the registry's order. Read
  // from the interface, never from a literal: a list written here would be the
  // second copy the task exists to forbid.
  static function order() {
    var reg = [for (t in kernel.emit.Registry.registry()) t.name()];
    var offered = Shell.stacks();
    assert(offered.length == reg.length,
      'the picker offers ${offered.length} stacks against ${reg.length} registered');
    for (i in 0...reg.length)
      assert(offered[i] == reg[i],
        'the picker offers "${offered[i]}" where the registry holds "${reg[i]}"');
    assert(reg.length > 0, "the registry is empty, so the picker offers nothing");
  }

  // The session holds one stack, defaulted to the registry's first entry, and
  // amended through the same whole-copy mutator every other value uses.
  static function held() {
    var s = Shell.start();
    assert(s.stack == Shell.stacks()[0],
      'the session opens on "${s.stack}", not the registry\'s first entry');
    for (n in Shell.stacks()) {
      var p = Shell.stk(s, n);
      assert(p.stack == n, 'the picker did not take "$n"');
      assert(p.frame == s.frame && p.page == s.page && p.peek == s.peek,
        'taking "$n" moved a value the pick does not own');
      assert(s.stack == Shell.stacks()[0], 'taking "$n" wrote through the held state');
    }
  }

  // A stack name reaches the chrome as a word, so it obeys the string law: a
  // registry entry that could not be spoken is a defect in the entry.
  static function spoken() {
    for (n in Shell.stacks()) {
      var w = Shell.cap(n);
      assert(Shell.chrome.indexOf(w) >= 0, '"$w" is not in the chrome string set');
      assert(w.length <= 32, '"$w" is over the chrome string ceiling');
      assert(n == n.toLowerCase() && n.indexOf(" ") < 0,
        '"$n" is not one lowercase lexicon word');
    }
  }

  // The picker's option and the File menu's item are one command: the select
  // dispatches by name, so a name the table does not carry is a dead option.
  static function offered() {
    var t = Shell.table();
    for (n in Shell.stacks()) {
      var w = Shell.cap(n);
      var hits = 0;
      for (c in t) if (c.name == w) { hits++; assert(c.menu == "File", '$w does not hang in File'); }
      assert(hits == 1, '$w stands ${hits} times on the command table');
    }
    var file = [for (g in Shell.menu()) if (g.name == "File") g].pop();
    assert(file != null, "the File menu is absent");
    for (n in Shell.stacks())
      assert([for (i in file.items) i.name].indexOf(Shell.cap(n)) >= 0,
        '${Shell.cap(n)} is offered by the picker and absent from the menu');
  }
}
