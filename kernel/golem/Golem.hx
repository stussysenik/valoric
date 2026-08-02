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
  // count — the grammar judges the answer either way. What it must carry is the
  // lexicon: a provider that is not told the closed word set answers in the
  // vocabulary it was trained on (HTML), and every such answer is refused at
  // gate 1 for a key it was never told to write. The words below are the ones
  // Ir.kindName/fnName/actName/spaceName/roleName emit, and TestGolem.lexicon
  // asserts this string names every NodeKind and every Role constructor, so a
  // widened algebra fails the gate here rather than silently going unspoken.
  public static inline var HOW =
"You write one JSON document in a fixed grammar. No prose, no markdown, no HTML.

Top level: {\"v\":0,\"cells\":[...],\"edges\":[...],\"root\":{...}}

A cell is state: {\"id\":\"count\",\"ty\":\"int\",\"init\":0}
  ty is one of: int str bool
  init matches ty: 0 for int, \"\" for str, false for bool.

A node is structure. Every node has \"id\" and \"k\". Kids carry \"pos\", a
base-64 sort key ascending over 0-9 A-Z a-z, e.g. \"a0\" \"aG\" \"aa\" \"b0\".
  {\"k\":\"stack\",\"dir\":\"v\",\"gap\":\"within-group\",\"kids\":[...]}
  {\"k\":\"grid\",\"cols\":\"3\",\"gap\":\"between-groups\",\"kids\":[...]}
  {\"k\":\"text\",\"content\":\"Hello\"}
  {\"k\":\"button\",\"label\":\"+1\",\"act\":{\"a\":\"incr\",\"cell\":\"count\"}}
  Every button carries an act. There is no decorative button: if nothing
  should change, write a text node instead.
  {\"k\":\"input\",\"cell\":\"draft\",\"placeholder\":\"Name\"}
  {\"k\":\"img\",\"src\":\"/logo.png\",\"alt\":\"Logo\"}
  dir is h or v. cols is the string \"2\" \"3\" \"4\" or \"6\", never a number.
  Every node inside a kids array carries \"pos\". The root node does not.
  gap is one of: micro inline within-group group-pad between-groups
  between-sections page

A node may carry \"role\", the part it plays in the document. Nine words:
  head   the headline of the page or of a section
  sub    a subheading under a headline
  body   a paragraph of prose
  note   fine print — a caption, a price note, an aside
  nav    a group of links or page buttons
  item   one entry of a list. A stack whose kids are all item is the list
  media  a picture with its caption
  val    a number or measured value shown in place
  none   the default. Omit the key rather than writing \"none\"
Write a role on every node that carries meaning. A document with no roles
is a page of nameless boxes, and it is the roles that make it a page:
  {\"id\":\"hero\",\"k\":\"text\",\"content\":\"Ramen Bar\",\"role\":\"head\",\"pos\":\"a0\"}

An act is what a button does:
  {\"a\":\"incr\",\"cell\":\"count\"}
  {\"a\":\"set\",\"cell\":\"page\",\"to\":\"menu\"}
  \"to\" matches the cell's ty exactly: 0 not \"0\" for an int cell,
  false not \"false\" for a bool cell. A reset button on an int cell is
  {\"a\":\"set\",\"cell\":\"count\",\"to\":0}

An edge shows a cell inside a node. It is the only way a value reaches a
node — never write a live value into \"content\":
  {\"src\":\"count\",\"fn\":\"show-int\",\"dst\":\"cnt\",\"slot\":\"text\"}
  fn converts src's type to the slot's: show-int (int to str),
  show-bool (bool to str), upper (str to str), id-str (str to str),
  read-int (str to int), count (list to int).
  slot is text (on a text node) or label (on a button).
  dst is the id of a node that exists in root.

Ids are one short lowercase word: cnt, inc, col, hero, price. Never
increment-button, never a hyphenated phrase.

Example, a counter:
{\"v\":0,\"cells\":[{\"id\":\"count\",\"ty\":\"int\",\"init\":0}],\"edges\":[{\"src\":\"count\",\"fn\":\"show-int\",\"dst\":\"cnt\",\"slot\":\"text\"}],\"root\":{\"id\":\"col\",\"k\":\"stack\",\"dir\":\"v\",\"gap\":\"within-group\",\"kids\":[{\"id\":\"cnt\",\"k\":\"text\",\"content\":\"0\",\"role\":\"val\",\"pos\":\"a0\"},{\"id\":\"inc\",\"k\":\"button\",\"label\":\"+1\",\"act\":{\"a\":\"incr\",\"cell\":\"count\"},\"pos\":\"aG\"}]}}

For a page with sections, make root a stack with dir v and gap
between-sections, and give each section its own stack: a text node with role
head, then body text, then whatever the section is for. Answer with the JSON
document alone.";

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

  // A provider that states no reasoning budget is sent no such field, so the
  // request body a provider without the knob carries is the body it carried
  // before the field existed.
  static function body(g: Provider, how: String, said: String): String {
    var b: Dynamic = {
      model: g.model,
      max_tokens: g.cap,
      messages: [{role: "system", content: how}, {role: "user", content: said}]
    };
    if (g.think != "") Reflect.setField(b, "reasoning_effort", g.think);
    return haxe.Json.stringify(b);
  }
}
