package sync.tests;

import kernel.canonical.Canonical;
import kernel.corpus.Corpus;

// Proves every corpus archetype is a valid IR document: load + parse +
// canonicalize succeeds. An archetype that fails here would fail in a real
// generation — the test is the gate. Seed.build needs a Wire, so it lives in
// TestGenerate; here we prove the document is well-formed.
class TestCorpus {
  static var pass = 0;
  static var fail = 0;

  static function ok(name: String, cond: Bool) {
    if (cond) { pass++; trace('PASS: $name'); }
    else { fail++; trace('FAIL: $name'); }
  }

  static function main() {
    for (name in Corpus.names()) {
      var json = Corpus.load(name);
      ok('$name loads', json != null);
      ok('$name non-empty', json != null && json.length > 0);

      try {
        var ir = Canonical.parse(json);
        ok('$name parses', ir != null);
      } catch (e: Dynamic) {
        ok('$name parses ($e)', false);
      }
    }

    trace('\nCorpus: $pass passed, $fail failed');
    if (fail > 0) trace("FAILED");
  }
}
