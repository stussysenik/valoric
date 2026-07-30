package tests;

import golem.Golem;
import golem.Golem.Msg;
import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;

// The proposer's strategy, proven without a key and without a socket. Everything
// asserted here is a pure function of its input, which is the point of splitting
// the core from the shell: what decides a good proposal is testable offline, and
// only the round trip needs money.
class TestGolem {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function has(hay: String, needle: String, why: String) {
    assert(hay.indexOf(needle) >= 0, '$why — "$needle" is absent');
  }

  // A vocabulary word must appear as a word. Substring matching is what made an
  // earlier version of this file vacuous: renaming the grid row to "xgrid" left
  // "grid" a substring, so the assertion passed over a grammar that no longer
  // taught the kind.
  static function word(hay: String, w: String, why: String) {
    var re = new EReg("(^|[^a-z0-9-])" + EReg.escape(w) + "([^a-z0-9-]|$)", "");
    assert(re.match(hay), '$why — "$w" appears in no word position');
  }

  // ---- the grammar names the whole algebra ---------------------------------

  // One sample per constructor. The length assertions below are what make this
  // non-vacuous: adding a constructor to the algebra and not to this array
  // fails before the grammar is even read.
  static final KINDS: Array<NodeKind> = [
    NStack(DV, Micro, []), NText(""), NButton("", AIncr("c")),
    NInput("c", ""), NEach("c", []), NImg("", ""), NGrid(C2, Micro, [])
  ];

  static final ACTS: Array<ActionData> = [
    ASet("c", VInt(0)), AToggle({root: "c", steps: []}), AIncr("c"),
    AAppend("l", "s", []), ADrop("l", XField("key")),
    APatch({root: "c", steps: []}, VInt(0)), AMove("a", "b", "k", null)
  ];

  static final TYS: Array<Ty> = [TInt, TStr, TBool, TList(TInt), TRec([])];

  // A vocabulary word the parser accepts must be a word the grammar teaches.
  // The reverse of the usual drift: the prompt is documentation of a closed
  // language, so an undocumented constructor is a document the model cannot
  // write and a capability the product does not have.
  static function vocabulary() {
    var g = Golem.grammar();

    // Asserted against the tables, not the whole grammar: prose elsewhere
    // mentions "stack, each or grid" in passing, and a mention is not a
    // definition. The table is where a kind is taught, so the table is what a
    // coverage assertion has to read.
    var nodeTable = Golem.rows();
    var actTable = Golem.acts();
    has(g, nodeTable, "the rendered node table reaches the prompt");
    has(g, actTable, "the rendered action table reaches the prompt");

    assert(KINDS.length == Type.getEnumConstructs(NodeKind).length,
      'NodeKind has ${Type.getEnumConstructs(NodeKind).length} constructors, the sample covers ${KINDS.length}');
    for (k in KINDS) word(nodeTable, Ir.kindName(k), "the node table defines every node kind");

    assert(ACTS.length == Type.getEnumConstructs(ActionData).length,
      'ActionData has ${Type.getEnumConstructs(ActionData).length} constructors, the sample covers ${ACTS.length}');
    for (a in ACTS) word(actTable, Ir.actName(a), "the action table defines every action");

    assert(TYS.length == Type.getEnumConstructs(Ty).length,
      'Ty has ${Type.getEnumConstructs(Ty).length} constructors, the sample covers ${TYS.length}');
    for (t in TYS) word(g, Ir.tyName(t), "the grammar teaches every type");

    // Only the λs with a wire form are taught. A collection λ carries a payload,
    // so readFn refuses it and no parsed document can hold one — teaching it
    // would invite a document the parser must reject.
    for (f in Ir.fns) word(g, Ir.fnName(f), "the grammar teaches every wire-form lambda");
    assert(Type.getEnumConstructs(Fn).length == 8,
      'Fn grew to ${Type.getEnumConstructs(Fn).length} constructors — review which have a wire form');
    for (name in ["project", "sort", "filter"])
      assert(g.indexOf('"$name"') < 0, 'the grammar must not teach "$name": it has no wire form');

    for (r in Ir.ranks) word(g, Ir.rankName(r), "the grammar teaches every space rank");
    for (c in Ir.cols) word(g, Ir.colsName(c), "the grammar teaches every column count");

    // The depth bound is stated as the number the parser enforces, not a copy.
    has(g, Std.string(Ir.MAX_DEPTH), "the grammar states the real nesting bound");
  }

  // ---- the example bank is gate-proven ------------------------------------

  // Examples are documents on disk, so this asserts the property that makes
  // them safe to put in a prompt: each one parses, and each one round-trips to
  // the bytes it is stored as. A prose example could satisfy neither.
  static function examples() {
    var paths = ["kernel/corpus/todos.json", "kernel/corpus/tracker.json"];
    var shot = Golem.shots(paths);
    for (p in paths) {
      var bytes = StringTools.trim(sys.io.File.getContent(p));
      switch Parse.parseApp(bytes) {
        case PApp(a):
          assert(Ser.serializeApp(a) == bytes, '$p round-trips to its stored bytes');
        case PRefusal(r):
          assert(false, '$p is an example the parser refuses: ${r.render()}');
      }
      has(shot, bytes, 'the shot text carries $p verbatim');
    }
  }

  // ---- response handling ---------------------------------------------------

  static function fences() {
    assert(Golem.unfence('{"v":0}') == '{"v":0}', "unfenced text is unchanged");
    assert(Golem.unfence('```json\n{"v":0}\n```') == '{"v":0}', "a json fence is stripped");
    assert(Golem.unfence('```\n{"v":0}\n```') == '{"v":0}', "a bare fence is stripped");
    assert(Golem.unfence('  \n{"v":0}\n ') == '{"v":0}', "surrounding space is trimmed");
    // An opening fence with no close is still unwrapped: the body is what the
    // parser must judge, and a missing close is the model's slip, not content.
    assert(Golem.unfence('```json\n{"v":0}') == '{"v":0}', "an unclosed fence is stripped");
  }

  static function bodies() {
    var ok = '{"choices":[{"message":{"content":"{\\"v\\":0}"},"finish_reason":"stop"}]}';
    var said = Golem.content(ok);
    assert(said.text == '{"v":0}', 'the content is extracted, got "${said.text}"');
    assert(!said.cut, "a stop reason of stop is not a truncation");

    var cut = '{"choices":[{"message":{"content":"{"},"finish_reason":"length"}]}';
    assert(Golem.content(cut).cut, "a stop reason of length is a truncation");

    // A reasoning model that spends its whole budget before the first output
    // byte returns a null content. Empty, never a crash — the parser refuses it
    // and the loop repairs.
    var none = '{"choices":[{"message":{"content":null},"finish_reason":"length"}]}';
    assert(Golem.content(none).text == "", "a null content reads as empty");

    var bad = '{"choices":[]}';
    var threw = try { Golem.content(bad); false; } catch (e: Dynamic) true;
    assert(threw, "a body with no choice is a transport failure");
  }

  // ---- repair strategy ----------------------------------------------------

  static function repairTurns() {
    assert(Golem.turns("", "anything").length == 0, "a first attempt appends no turn");

    // A truncated body is unfinished, not wrong. Replaying it would re-teach the
    // document that overran the ceiling, so nothing is replayed.
    var cut = Golem.turns(Golem.CUT, '{"v":0');
    assert(cut.length == 1, 'a truncation appends one turn, got ${cut.length}');
    assert(cut[0].role == "user", "the truncation turn comes from the user");
    for (m in cut) assert(m.role != "assistant", "a truncated body is never replayed");

    // An invalid body is wrong, so the model sees its own bytes beside the
    // gate's pathed refusal.
    var why = 'root.kids[0].cell: input binds cell "bill" which is int, inputs need str';
    var bad = Golem.turns(why, '{"v":0}');
    assert(bad.length == 2, 'an invalid body appends two turns, got ${bad.length}');
    assert(bad[0].role == "assistant" && bad[0].content == '{"v":0}',
      "the model's own bytes are replayed first");
    assert(bad[1].role == "user", "the refusal is handed back as a user turn");
    has(bad[1].content, why, "the repair turn carries the pathed refusal verbatim");

    // With nothing to replay there is no turn to build, so the loop ends rather
    // than asking the model to correct a document it never saw.
    assert(Golem.turns(why, "").length == 0, "no prior content means no repair turn");
  }

  static function request() {
    var body = Golem.ask(Golem.CEREBRAS, [({role: "user", content: "hi"} : Msg)]);
    var d: Dynamic = haxe.Json.parse(body);
    assert(d.model == Golem.CEREBRAS.model, "the pinned model is sent");
    assert(d.response_format.type == "json_object", "JSON mode is requested");
    assert(d.max_tokens == Golem.CEREBRAS.cap, "the token ceiling is sent");
    var ms: Array<Dynamic> = d.messages;
    assert(ms.length == 1 && ms[0].content == "hi", "the messages are carried in order");
  }

  static function absentKey() {
    assert(Golem.key("VALORIC_NO_SUCH_KEY") == "", "an unset key reads as empty, never as a failure");
  }

  static function main() {
    vocabulary();
    examples();
    fences();
    bodies();
    repairTurns();
    request();
    absentKey();

    Sys.println('TestGolem: ${passed} passed, ${failed} failed');
    if (failed > 0) Sys.exit(1);
  }
}
