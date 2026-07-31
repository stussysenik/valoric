package kernel.golem;

import kernel.ir.Ir;
import kernel.golem.Provider;
import kernel.golem.Wire;

// The provider side of a seam the kernel already holds the judge for. A golem
// returns bytes, never an App: those bytes face gate 1 and gate 2 exactly as
// bytes typed by a hand do, so a provider cannot widen the algebra, suppress a
// refusal, or make an invalid document valid. It can only propose.
class Golem {
  // The prompt names the shape and stops. Persuasion buys nothing a gate would
  // count — the grammar judges the answer either way.
  static inline var HOW = "Answer with one JSON document and no prose.";

  // Text becomes candidate document bytes, answered through a continuation. A
  // fault carries its refusal rather than collapsing to no bytes: empty bytes
  // read as a grammar refusal at gate 1, which would misname the boundary that
  // actually gave way. This is the shape a wire that answers later can drive,
  // so it is the one the face's target uses.
  public static function spawn(g: Provider, w: Wire, prompt: String, back: Answer->Void): Void {
    w(g, body(g, HOW, prompt), r -> back(switch settle(r) {
      case WBody(b): ABytes(b);
      case WFault(f, m): ANo(no(g, f, m));
    }));
  }

  // The synchronous driver over that same policy — one body, two drivers, as
  // the repair loop already is. Correct only on a wire that answers inside the
  // call: an async wire leaves this reading the empty string it started with,
  // which is why the face calls `spawn`.
  public static function create(g: Provider, w: Wire, prompt: String): String {
    var out = "";
    spawn(g, w, prompt, a -> out = switch a {
      case ABytes(b): b;
      case ANo(_): "";
    });
    return out;
  }

  // The existing Proposer, signature unchanged. This shape returns bytes and
  // cannot carry a fault, so a provider failure returns the input: the loop's
  // identical-bytes stop ends the attempt and nothing further is spent. `ask` is
  // the shape that keeps the fault.
  public static function repair(g: Provider, w: Wire): Proposer {
    return function(bytes: String, why: Refusal): String {
      var out = bytes;
      w(g, body(g, HOW, mend(bytes, why)), r -> out = switch settle(r) {
        case WBody(b): b;
        case WFault(_, _): bytes;
      });
      return out;
    };
  }

  // The async proposer: a provider fault survives as a Refusal the driver puts
  // last in the trail, so the caller learns which boundary gave way rather than
  // catching an exception.
  public static function ask(g: Provider, w: Wire): Asker {
    return function(bytes: String, why: Refusal, back: Answer->Void): Void {
      w(g, body(g, HOW, mend(bytes, why)), r -> back(switch settle(r) {
        case WBody(b): ABytes(b);
        case WFault(f, m): ANo(no(g, f, m));
      }));
    };
  }

  // Gate is closed at the document's two gates and this change does not widen
  // the algebra. No bytes arrived, so the fault lands at the shape gate with a
  // path naming the seam and which boundary gave way. Whether Gate should carry
  // a wire branch of its own is an open question, not decided here.
  public static function no(g: Provider, f: Fault, msg: String): Refusal {
    return {
      gate: G1Shape,
      path: 'golem/${Reg.name(g.kind)}/${Wires.faultName(f)}',
      msg: msg
    };
  }

  // The wire's fault or the response's own, decided once: a caller never has to
  // ask twice which kind of failure it is holding.
  static function settle(r: Wired): Wired {
    return switch r {
      case WFault(_, _): r;
      case WBody(b): answer(b);
    };
  }

  // A provider's wire is foreign JSON, not a canonical document, so haxe.Json
  // reads it and every unexpected shape is a fault rather than an exception. An
  // exhausted allowance is told apart from a bad answer by the error's type.
  static function answer(body: String): Wired {
    var o: Dynamic = try haxe.Json.parse(body) catch (e: Dynamic) return WFault(Junk, "response is not JSON");
    var err = Reflect.field(o, "error");
    if (err != null) {
      var msg = Std.string(Reflect.field(err, "message"));
      var kind = Std.string(Reflect.field(err, "type")).toLowerCase();
      var spent = kind.indexOf("quota") >= 0 || kind.indexOf("rate") >= 0;
      return WFault(spent ? Quota : Junk, msg);
    }
    var cs: Array<Dynamic> = try cast Reflect.field(o, "choices") catch (e: Dynamic) return WFault(Junk, "response carries no choice");
    if (cs == null || cs.length == 0) return WFault(Junk, "response carries no choice");
    var m = Reflect.field(cs[0], "message");
    var c = m == null ? null : Reflect.field(m, "content");
    return c == null ? WFault(Junk, "the choice carries no content") : WBody(Std.string(c));
  }

  // What the provider is shown: the bytes it must mend and the refusal they
  // earned, path first — the same text a hand reads in the status strip.
  static function mend(bytes: String, why: Refusal): String {
    return why.render() + "\n" + bytes;
  }

  static function body(g: Provider, how: String, said: String): String {
    return haxe.Json.stringify({
      model: g.model,
      max_tokens: g.cap,
      messages: [{role: "system", content: how}, {role: "user", content: said}]
    });
  }
}
