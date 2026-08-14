package golem.tests;

import golem.Intake;

// The intake front door, proven pure under `--interp`. The opening question set
// must be legal (≤3 fields, every name Face-Law-clean, every pick option a word
// the grammar speaks); the Name gate must refuse the four forbidden classes and
// accept ordinary nouns; and the lexicon check must hold a pick to the grammar.
class TestIntake {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  // The four forbidden classes of a field name, each refused. A name the grammar
  // leaks into is as illegal as a sentence of prose.
  static function nameRefusals() {
    // empty / over the chrome ceiling
    assert(!Intake.legalName(""), "empty name refused");
    assert(!Intake.legalName("this name is far far too long for a chrome label"), "over 32 refused");

    // IR vocabulary leaks
    assert(!Intake.legalName("stack"), "grammar word refused");
    assert(!Intake.legalName("the node count"), "grammar word as compound refused");
    assert(!Intake.legalName("Stack"), "grammar word is case-insensitive");

    // prose tells
    assert(!Intake.legalName("press the button"), "instruction refused");
    assert(!Intake.legalName("click to continue"), "click refused");
    assert(!Intake.legalName("your app"), "second person refused");
    assert(!Intake.legalName("not built yet"), "roadmap state refused");
    assert(!Intake.legalName("error"), "error refused");
    assert(!Intake.legalName("so you can"), "excuse refused");
  }

  // Ordinary nouns pass.
  static function nameAccepts() {
    assert(Intake.legalName("Purpose"), "noun accepted");
    assert(Intake.legalName("Tracks"), "noun accepted");
    assert(Intake.legalName("Layout"), "noun accepted");
    assert(Intake.legalName("Qty"), "short noun accepted");
    assert(Intake.legalName("A 32-char name exactly in bounds"), "32-char name accepted");
  }

  // The lexicon is the grammar's own vocabulary: every emitted word is in, and a
  // word the grammar never speaks is out.
  static function lexiconBounds() {
    assert(Intake.isLexicon("stack"), "kind name in lexicon");
    assert(Intake.isLexicon("grid"), "kind name in lexicon");
    assert(Intake.isLexicon("each"), "kind name in lexicon");
    assert(Intake.isLexicon("screen"), "kind name in lexicon");
    assert(Intake.isLexicon("text"), "kind name in lexicon");
    assert(Intake.isLexicon("head"), "role name in lexicon");
    assert(Intake.isLexicon("within-group"), "rank name in lexicon");
    assert(Intake.isLexicon("+"), "bin name in lexicon");
    assert(Intake.isLexicon("set"), "action name in lexicon");
    assert(Intake.isLexicon("sort"), "fn name in lexicon");
    assert(Intake.isLexicon("list"), "ty name in lexicon");
    assert(Intake.isLexicon("int"), "ty name in lexicon");
    assert(!Intake.isLexicon("restaurant"), "non-grammar word out");
    assert(!Intake.isLexicon("dashboard"), "non-grammar word out");
    assert(!Intake.isLexicon(""), "empty is not in the lexicon");
  }

  // A pick whose option is not a grammar word is an illegal field: the form would
  // offer something the grammar cannot express.
  static function illegalPick() {
    var bad: Field = {id: "x", name: "Kind", kind: FPick(["stack", "restaurant"]), val: "stack"};
    assert(!Intake.legalField(bad), "pick with non-grammar option refused");

    var good: Field = {id: "x", name: "Kind", kind: FPick(["stack", "grid", "each"]), val: "stack"};
    assert(Intake.legalField(good), "pick of grammar words accepted");

    // A pick option that is itself a grammar-leak word is still refused, even
    // though it is lexicon — lexicon is necessary, not sufficient, for a name,
    // but for a pick option lexicon IS the rule, and "stack" passes as an option.
    var withKind: Field = {id: "x", name: "Kind", kind: FPick(["screen", "text"]), val: "screen"};
    assert(Intake.legalField(withKind), "kind names are valid pick options");
  }

  // The opening set: at most three fields, every name legal, every pick option in
  // the grammar. This is the contract the front door ships behind.
  static function openingSet() {
    var open = Intake.first();
    assert(open.length <= 3, 'at most three opening fields, got ${open.length}');
    assert(Intake.legalFields(open), "the opening set is legal as a whole");

    // Each name is bounded and clean on its own, independent of the set check.
    for (f in open) {
      assert(f.name.length > 0 && f.name.length <= Intake.MAX_CHARS,
        '${f.id} name within ceiling, got "${f.name}"');
      assert(Intake.legalName(f.name), '${f.id} name is Face-Law clean, got "${f.name}"');
    }

    // Every FPick option is a word the grammar speaks.
    for (f in open) switch f.kind {
      case FPick(opts): for (o in opts) assert(Intake.isLexicon(o), '${f.id} option "$o" in lexicon');
      case FText | FNum(_) | FDrop: true;
    }
  }

  static function main() {
    nameRefusals();
    nameAccepts();
    lexiconBounds();
    illegalPick();
    openingSet();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
