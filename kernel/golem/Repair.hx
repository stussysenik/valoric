package kernel.golem;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;

// The repair loop: parse bytes, and on a typed refusal ask the provider to
// mend them. One attempt — a second failure returns the refusal, because a
// provider that fails twice is naming a shape the grammar cannot reach, not a
// transient error. The wire is injected so the loop runs offline against a tape.
class Repair {
  // Parse raw provider bytes. On a passing gate 2, return the canonical
  // serialization of the parsed App. On refusal, run one repair attempt through
  // the golem wire and re-parse. A repair that still fails returns the refusal
  // with its path and message intact.
  public static function parseWithRepair(bytes: String, g: Provider, w: Wire): ParseResult {
    switch Parse.parseApp(bytes) {
      case PApp(app): return Ok(Ser.serializeApp(app));
      case PRefusal(why):
        var mend = Golem.repair(g, w);
        var fixed = mend(bytes, why);
        switch Parse.parseApp(fixed) {
          case PApp(app): return Ok(Ser.serializeApp(app));
          case PRefusal(why2): return Fail(why2);
        }
    }
  }
}

enum ParseResult {
  Ok(doc: String);
  Fail(why: kernel.ir.Ir.Refusal);
}
