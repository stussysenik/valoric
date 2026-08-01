package tests;

import golem.Golem;
import golem.Golem.Msg;
import golem.Golem.Picked;
import kernel.golem.Provider;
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
    NInput("c", ""), NEach("c", []), NImg("", ""), NGrid(C2, Micro, []),
    NScreen("s", [])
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
    // coverage assertion has to read. The λs, operators and cell origins are
    // tables of their own, so their coverage reads those.
    var nodeTable = Golem.rows();
    var actTable = Golem.acts();
    var cellTable = Golem.cells();
    var fnTable = Golem.fns();
    var opRow = Golem.ops();
    has(g, nodeTable, "the rendered node table reaches the prompt");
    has(g, actTable, "the rendered action table reaches the prompt");
    has(g, cellTable, "the rendered cell table reaches the prompt");
    has(g, fnTable, "the rendered fn table reaches the prompt");
    has(g, opRow, "the rendered operator row reaches the prompt");

    assert(KINDS.length == Type.getEnumConstructs(NodeKind).length,
      'NodeKind has ${Type.getEnumConstructs(NodeKind).length} constructors, the sample covers ${KINDS.length}');
    for (k in KINDS) word(nodeTable, Ir.kindName(k), "the node table defines every node kind");

    assert(ACTS.length == Type.getEnumConstructs(ActionData).length,
      'ActionData has ${Type.getEnumConstructs(ActionData).length} constructors, the sample covers ${ACTS.length}');
    for (a in ACTS) word(actTable, Ir.actName(a), "the action table defines every action");

    assert(TYS.length == Type.getEnumConstructs(Ty).length,
      'Ty has ${Type.getEnumConstructs(Ty).length} constructors, the sample covers ${TYS.length}');
    for (t in TYS) word(g, Ir.tyName(t), "the grammar teaches every type");

    // A λ with a wire form is one row. A collection λ carries a payload, so
    // readFn refuses it and no parsed document can hold one — teaching it would
    // invite a document the parser must reject. The names come from Ir.fnName,
    // never from a list kept in the prompt.
    for (f in Ir.fns) word(fnTable, Ir.fnName(f), "the fn table teaches every wire-form lambda");
    assert(Type.getEnumConstructs(Fn).length == 9,
      'Fn grew to ${Type.getEnumConstructs(Fn).length} constructors — review which have a wire form');
    for (name in ["project", "sort", "filter"])
      assert(g.indexOf('"$name"') < 0, 'the grammar must not teach "$name": it has no wire form');

    // The operators and the derived cell are vocabulary rows too, so the same
    // table coverage binds them: an operator Ir.bins holds must be a row, and
    // the cell table must teach the from origin.
    for (b in Ir.bins) word(opRow, Ir.binName(b), "the operator row teaches every bin");
    word(cellTable, "from", "the cell table teaches the derived cell");
    word(cellTable, "init", "the cell table teaches the authored cell");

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

  // ---- the section ask -----------------------------------------------------

  // A scratch corpus under the build directory. The derivation is measured by
  // adding a file, so it is measured here rather than in kernel/corpus/, which
  // three other gates are reading.
  static final SHOT = "bin/golem/shot";

  // The names the scratch directory currently holds, read from disk and sorted
  // the way the corpus read sorts them. Derived, so "add a file" is a file
  // written, never a name typed.
  static function held(): Array<String> {
    var ns = [for (f in sys.FileSystem.readDirectory('$SHOT/${Golem.SECT}'))
      if (f.length > 5 && f.substr(-5) == ".json") Golem.SECT + f.substr(0, f.length - 5)];
    ns.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
    return ns;
  }

  // The whole request as it goes to the wire: encoded by `ask`, then decoded
  // back, so what is asserted is what a provider would read and not the
  // arguments it was built from.
  static function wire(msgs: Array<Msg>): String {
    var d: Dynamic = haxe.Json.parse(Golem.ask(Reg.pinned(), msgs));
    var ms: Array<Dynamic> = d.messages;
    return [for (m in ms) Std.string(m.role) + "\n" + Std.string(m.content)].join("\n");
  }

  static function sections() {
    // The shot list is the sect/ rows of the one corpus read. Asserted against
    // that read rather than against a count, so a fifth section is covered and
    // a section that stops being corpus is not.
    var want = [for (n in tests.Parity.corpus()) if (StringTools.startsWith(n, Golem.SECT))
      '${tests.Parity.DIR}/$n.json'];
    var paths = Golem.sectPaths();
    assert(want.length >= 4, 'the corpus holds the section set, got ${want.length}');
    assert(paths.join(",") == want.join(","),
      'the shots are every sect/ row of the corpus read\n  got  ${paths.join(",")}\n  want ${want.join(",")}');

    // Each shot is a document the kernel's own gates already accept, on the
    // same terms as the whole-app examples above.
    for (p in paths) {
      var bytes = StringTools.trim(sys.io.File.getContent(p));
      switch Parse.parseApp(bytes) {
        case PApp(a): assert(Ser.serializeApp(a) == bytes, '$p round-trips to its stored bytes');
        case PRefusal(r): assert(false, '$p is a shot the parser refuses: ${r.render()}');
      }
    }

    // The recorded request: a standing page, asked for one more band. The host
    // is a document that is not itself a shot — reading the host from the
    // section set made this assertion vacuous, since the bytes reached the
    // request as an example whether or not the ask carried them at all.
    var hostPath = '${tests.Parity.DIR}/brand.json';
    assert(paths.indexOf(hostPath) < 0, "the host is not one of the shots, or the host assertion is vacuous");
    var host = StringTools.trim(sys.io.File.getContent(hostPath));
    var req = wire(Golem.sectAsk(host, "a pricing band"));
    has(req, host, "the request carries the standing document verbatim");
    for (p in paths)
      has(req, StringTools.trim(sys.io.File.getContent(p)), 'the request carries the shot $p verbatim');
    has(req, Golem.grammar(), "the request carries the grammar");

    // The answer is a part, stated as one. A request that does not say so is a
    // request for a replacement, which is the grain this change exists to fix.
    word(req, "ADDED", "the request states the answer is added");
    has(req, "never replaces the document above", "the request refuses a replacement");

    // A fifth section file changes the request, with no edit to golem/Golem.hx.
    // The names are read from the directory, so the act measured is writing a
    // file — not typing a path.
    var dir = '$SHOT/${Golem.SECT}';
    if (sys.FileSystem.exists(dir)) for (f in sys.FileSystem.readDirectory(dir)) sys.FileSystem.deleteFile('$dir/$f');
    else mk(dir);
    for (p in paths) sys.io.File.saveContent('$dir/${p.split("/").pop()}', sys.io.File.getContent(p));

    var four = Golem.sectPaths(held(), SHOT);
    var before = wire(Golem.sectAsk(host, "a pricing band", four));

    var plant = '{"cells":[],"edges":[],"root":{"dir":"v","gap":"micro","id":"plant","k":"stack","kids":[]},"v":0}';
    sys.io.File.saveContent('$dir/plant.json', plant);
    var five = Golem.sectPaths(held(), SHOT);
    var after = wire(Golem.sectAsk(host, "a pricing band", five));

    assert(five.length == four.length + 1, 'a fifth file is a fifth shot, got ${five.length} from ${four.length}');
    assert(before.indexOf(plant) < 0, "the fifth shot is absent before the file exists");
    has(after, plant, "the fifth shot reaches the request");
    assert(after != before, "a fifth section file changes the request");
  }

  static function mk(dir: String) {
    var seen = "";
    for (part in dir.split("/")) {
      seen = seen == "" ? part : '$seen/$part';
      if (!sys.FileSystem.exists(seen)) sys.FileSystem.createDirectory(seen);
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
    var p = Reg.pinned();
    var body = Golem.ask(p, [({role: "user", content: "hi"} : Msg)]);
    var d: Dynamic = haxe.Json.parse(body);
    assert(d.model == p.model, "the pinned model is sent");
    assert(d.response_format.type == "json_object", "JSON mode is requested");
    assert(d.max_tokens == p.cap, "the token ceiling is sent");
    var ms: Array<Dynamic> = d.messages;
    assert(ms.length == 1 && ms[0].content == "hi", "the messages are carried in order");
  }

  static function absentKey() {
    assert(Golem.key("VALORIC_NO_SUCH_KEY") == "", "an unset key reads as empty, never as a failure");
  }

  // An environment that holds exactly the named variables. Injected rather than
  // set, so the choice is measured without a process environment and without a
  // socket.
  static function env(held: Map<String, String>): String->String {
    return n -> held.exists(n) ? held.get(n) : "";
  }

  // The registry is a registry: more than one row, each with its own endpoint,
  // its own pinned model, and its own variable derived from its one name.
  static function registry() {
    var ks = Reg.order();
    assert(ks.length >= 2, 'the fallback order holds more than one provider, got ${ks.length}');

    var urls = new Map<String, Bool>();
    var vars = new Map<String, Bool>();
    for (k in ks) {
      var p = Reg.of(k);
      assert(p.kind == k, 'Reg.of returns the row it was asked for, got ${Reg.name(p.kind)}');
      assert(p.model != "" && p.model.indexOf("latest") < 0, 'the model id is pinned, got "${p.model}"');
      assert(p.cap > 0 && p.wait > 0, 'both request limits are set on ${Reg.name(k)}');
      assert(!urls.exists(p.url), 'each provider has its own endpoint, ${p.url} repeats');
      urls.set(p.url, true);
      var e = Reg.env(k);
      assert(e == Reg.name(k).toUpperCase() + "_API_KEY", 'the variable is derived from the name, got $e');
      assert(!vars.exists(e), '$e names two providers');
      vars.set(e, true);
    }
    assert(Reg.pinned().kind == ks[0], "the pinned provider is the first of the order");
  }

  // The fallback: the order is walked, the first key present wins, and a run
  // with no key at all refuses by naming every variable it looked for.
  static function fallback() {
    var ks = Reg.order();
    // A one-row registry has no fallback to measure; `registry` already failed
    // on it, and reading past the order here would crash instead of reporting.
    if (ks.length < 2) return;
    var first = Reg.env(ks[0]);
    var second = Reg.env(ks[1]);

    switch Golem.pick(env([first => "k1", second => "k2"])) {
      case PGot(p, k):
        assert(p.kind == ks[0], 'both keys present selects the first, got ${Reg.name(p.kind)}');
        assert(k == "k1", 'the selected provider carries its own key, got "$k"');
      case PNone(why): assert(false, 'both keys present must select a provider, got "$why"');
    }

    // The clause emit task 9 names: the first provider's key absent, the second
    // present, and the second is what answers.
    switch Golem.pick(env([second => "k2"])) {
      case PGot(p, k):
        assert(p.kind == ks[1], 'the first key absent selects the second, got ${Reg.name(p.kind)}');
        assert(k == "k2", 'the second provider carries its own key, got "$k"');
      case PNone(why): assert(false, 'the second key alone must select the second provider, got "$why"');
    }

    // Whitespace is not a key: a variable exported empty must fall through
    // rather than select a provider that will be refused at the wire.
    switch Golem.pick(env([first => "   ", second => "k2"])) {
      case PGot(p, _): assert(p.kind == ks[1], "a blank key falls through to the next provider");
      case PNone(why): assert(false, 'a blank first key must fall through, got "$why"');
    }
  }

  // No key anywhere: the refusal names the variables, and nothing was sent.
  static function keyless() {
    var before = Golem.trips;
    var got = Golem.made("a counter", "", env(new Map()));
    switch got {
      case MFail(why):
        var ks = Reg.order();
        for (k in ks) has(why, Reg.env(k), "the refusal names every variable it looked for");
        if (ks.length >= 2) assert(why.indexOf(Reg.env(ks[0])) < why.indexOf(Reg.env(ks[1])),
          "the variables are named in the order they were looked for");
      case MApp(_, _): assert(false, "a keyless run must not accept a document");
      case MTrail(_): assert(false, "a keyless run must not reach the repair loop");
    }
    // `post` counts every round trip it opens at the one place it opens them,
    // so this is the measurement behind "no network call is made".
    assert(Golem.trips == before, 'a keyless run opens no round trip, got ${Golem.trips - before}');
    switch Golem.pick(env(new Map())) {
      case PNone(_): assert(true, "");
      case PGot(p, _): assert(false, 'no key present must select nothing, got ${Reg.name(p.kind)}');
    }
  }

  static function main() {
    vocabulary();
    examples();
    sections();
    fences();
    bodies();
    repairTurns();
    request();
    absentKey();
    registry();
    fallback();
    keyless();

    Sys.println('TestGolem: ${passed} passed, ${failed} failed');
    if (failed > 0) Sys.exit(1);
  }
}
