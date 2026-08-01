package tests;

import kernel.emit.Target;

// The registry's gate. A target is an entry, so the claims are about the
// registry as data: it answers by name, it answers null for a name nothing
// carries, no two entries share a name, and holding it cannot change it. The
// interface's own claim — a missing case is a compile error — is proven by
// tests.neg.NegTarget, which must not compile.
class TestTarget {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    // Typed: a stub satisfying every method is a Target, and the registry's
    // element type accepts it.
    var stub: Target = new Stub();
    assert(stub.name() == "stub", "the stub does not answer its name");
    assert(stub.ext() == ".txt", "the stub does not answer its extension");

    var reg = kernel.emit.Registry.registry();

    // By name: every registered target is findable by the name it states, and
    // nothing else is.
    for (t in reg) assert(kernel.emit.Registry.find(t.name()) == t, 'find lost ${t.name()}');
    assert(kernel.emit.Registry.find("stub") == null, "an unregistered target was found");
    assert(kernel.emit.Registry.find("") == null, "the empty name found a target");

    // Unique: two entries under one name would make find's answer depend on
    // declaration order, and the picker would offer the same word twice.
    var seen = new Map<String, Bool>();
    for (t in reg) {
      assert(!seen.exists(t.name()), 'two targets are named ${t.name()}');
      seen.set(t.name(), true);
    }

    // A copy: the registry is data the tree owns, not a handle a caller edits.
    reg.push(stub);
    assert(kernel.emit.Registry.registry().length == reg.length - 1, "registry() handed out its own array");

    Sys.println('TestTarget: $passed passed, $failed failed');
    Sys.exit(failed == 0 ? 0 : 1);
  }
}
