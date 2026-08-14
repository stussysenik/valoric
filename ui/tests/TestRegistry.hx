package ui.tests;

import ui.Shell;

// Standalone proof the command registry is one table keyed by id and rendered
// per page. Kept out of TestShell because that module switches over node kinds
// the grammar drift has left open; this file touches only the registry seam.
class TestRegistry {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) { passed++; }
    else { failed++; Sys.println('FAIL: $msg'); }
  }

  // The chrome law, inlined so this file has no dependency on TestShell.law.
  static function law(s: String) {
    assert(s.length > 0, "a chrome string is never empty");
    assert(s.length <= 32, 'chrome string "$s" is over the 32-character ceiling');
    assert(s.split(" ").length <= 2, 'chrome string "$s" is a phrase, not a noun or command');
    assert(s.charAt(0) == s.charAt(0).toUpperCase(), 'chrome string "$s" does not read as a label');
    assert(s.indexOf(".") < 0 && s.indexOf("!") < 0, 'chrome string "$s" is punctuated like prose');
    for (w in ["cell", "edge", "node", "slot", "stack"])
      assert(s.toLowerCase().indexOf(w) < 0, 'chrome string "$s" leaked the grammar word "$w"');
    for (w in ["you", "your", "press the", "click", "error", "not built", "yet", "coming"])
      assert(s.toLowerCase().indexOf(w) < 0, 'chrome string "$s" instructs or excuses: "$w"');
  }

  static function main() {
    // The universal table: every id appears exactly once here. This is the one
    // source of truth the per-page commands(p) filter down from.
    var uni = Shell.phaseCommands();
    var seen: Array<String> = [];
    for (c in uni) {
      assert(seen.indexOf(c.id) < 0, 'the id "${c.id}" is not unique in the universal set');
      seen.push(c.id);
      var seg = c.id.split(".");
      assert(seg.length >= 1 && seg.length <= 2, 'the id "${c.id}" is not one or two segments');
      for (s in seg)
        assert(s == s.toLowerCase() && s.indexOf("-") < 0 && s.length > 0,
          'the id "${c.id}" carries a capital, a hyphen, or an empty segment');
      assert(Shell.chrome.indexOf(c.name) >= 0, 'the name "${c.name}" is not in the chrome set');
      law(c.name);
    }
    // Every page verb is present in the universal set (page tabs always show).
    for (verb in ["page.design", "page.logic", "page.motion"]) {
      assert(seen.indexOf(verb) >= 0, 'the universal set carries no "$verb" page tab');
    }
    // resolve() round-trips every name to its id, and every id to itself.
    for (c in uni) {
      var byName = Shell.resolve(c.name);
      assert(byName != null && byName.id == c.id, 'resolve("${c.name}") did not find "${c.id}"');
      var byId = Shell.resolve(c.id);
      assert(byId != null && byId.id == c.id, 'resolve("${c.id}") did not find itself');
    }
    // resolve refuses a word the registry does not carry.
    assert(Shell.resolve("NotACommand") == null, 'resolve("NotACommand") should refuse');

    // Per-page: a page's list is non-empty, carries no duplicate id (a page
    // must not list the same act twice), and carries one command per panel the
    // page declares. Panel commands are a per-page overlay — they extend the
    // page-less universal set rather than duplicate it.
    for (p in Shell.pages) {
      var cs = Shell.commands(p);
      assert(cs.length > 0, 'the $p registry is empty');
      var ps: Array<String> = [];
      for (c in cs) {
        assert(ps.indexOf(c.id) < 0, 'the $p registry lists "${c.id}" twice');
        ps.push(c.id);
      }
      for (pn in Shell.panes(p)) {
        var id = "panel." + pn.toLowerCase();
        var hit = false;
        for (c in cs) if (c.id == id) hit = true;
        assert(hit, 'the $p registry carries no "$id" command');
      }
    }
    // Insert is Design-only: it must not leak onto Logic (no artboard there).
    for (c in Shell.commands(PLogic)) assert(c.id != "insert", 'insert leaked onto the Logic page');
    var designHasInsert = false;
    for (c in Shell.commands(PDesign)) if (c.id == "insert") designHasInsert = true;
    assert(designHasInsert, 'insert is missing from the Design page');

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTREGISTRY FAILED ($failed failures)';
  }
}
