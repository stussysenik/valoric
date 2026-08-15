package golem;

import kernel.ir.Ir;
import kernel.ir.Repair;
import kernel.ir.Ser;
import kernel.golem.Provider;

// The proposer side of a seam the kernel already proved. `Repair` bounds the
// loop at two proposer invocations and returns the refusal trail in encounter
// order; nothing here widens that bound, and nothing here parses. A provider
// returns bytes, the parser judges them, so a model cannot make an invalid
// document valid — it can only propose.
//
// Architecture: functional core, imperative shell. Everything that decides what
// a good proposal is (`grammar`, `content`, `turns`) is pure and total, so the
// strategy is testable with no key and no network. Only `post` does I/O.

// The provider registry is `kernel.golem.Reg` and there is no second one. It is
// a closed enum, so adding a provider is adding a constructor and the compiler
// enumerates every switch that must answer for it; a record keyed by a string
// would let a name be invented at a call site. Everything a provider carries —
// endpoint, pinned model, token ceiling, timeout — lives in that one file. What
// stays here is this subsystem's request policy, which is the same for every
// row and therefore not a per-provider field.

// One turn of the conversation. Kept as a record so `turns` stays pure and the
// history is inspectable in a test.



@:structInit class Msg {
  public var role: String;
  public var content: String;
}

// What one round trip produced: the text, and whether the model stopped because
// it ran out of room. Truncation is not wrongness — the body is unfinished — so
// the two need different repair turns.



@:structInit class Said {
  public var text: String;
  public var cut: Bool;
}

// The outcome of a whole generation: the accepted document's bytes, or the
// refusals that ended it. `tries` counts proposer invocations after the first,
// so it is the kernel's own attempt count.
enum Made {
  MApp(bytes: String, tries: Int);
  MTrail(trail: Array<Refusal>);
  MFail(why: String);
}

// Which provider answers, or why none can. A refusal carries no provider and no
// key, so the branch that reaches the network is unreachable without one.
enum Picked {
  PGot(p: Provider, key: String);
  PNone(why: String);
}

class Golem {
  // Low, because the document is judged by a grammar and not by taste; a warmer
  // sample buys variety the gate then refuses.
  public static inline var TEMP = 0.2;

  // Rate-limit waits, not repair attempts: a 429 must not consume the budget
  // the grammar's refusals are paid for.
  public static inline var WAITS = 6;

  // The truncation marker, carried as a refusal-shaped string so one repair
  // path handles both failure kinds.
  public static inline var CUT = "the response was cut off at the token ceiling";

  // ---- functional core ------------------------------------------------------

  // The node table, as data. A row pairs a constructor with the wire keys that
  // constructor carries; the name is never typed, it comes from `Ir.kindName`,
  // so renaming a kind renames it here. A test asserts the array covers every
  // constructor, which is what makes an added kind a failing gate rather than a
  // capability the model is never told about.
  static final NODES: Array<{k: NodeKind, doc: String}> = [
    {k: NStack(DV, Micro, []), doc: '{"dir":"v"|"h","gap":Rank,"kids":[Node]}'},
    {k: NGrid(C2, Micro, []),  doc: '{"cols":Cols,"gap":Rank,"kids":[Node]}'},
    {k: NText(""),             doc: '{"content":"..."}'},
    {k: NButton("", AIncr("c")), doc: '{"label":"...","act":Act}'},
    {k: NInput("c", ""),       doc: '{"cell":<a str cell>,"placeholder":"..."}'},
    {k: NEach("c", []),        doc: '{"src":<a list-of-rec cell>,"kids":[Node]}'},
    {k: NImg("", ""),          doc: '{"src":"...","alt":"..."}'},
    {k: NScreen("s", []),      doc: '{"at":<a str cell naming the shown screen>,"kids":[Node]}'}
  ];

  // The action table, on the same terms. A single constructor may have two wire
  // forms (a toggle takes a cell or a path), so rows are keyed by constructor
  // and a row may document both.
  static final ACTS: Array<{a: ActionData, doc: String}> = [
    {a: ASet("c", VInt(0)), doc: '{"a":"set","cell":c,"to":Val}'},
    {a: AIncr("c"),         doc: '{"a":"incr","cell":<an int cell>}'},
    {a: AToggle({root: "c", steps: []}),
     doc: '{"a":"toggle","cell":<a bool cell>}   or   {"a":"toggle","path":Path}'},
    {a: AAppend("l", "s", []),
     doc: '{"a":"append","list":<a list-of-rec cell>,"seq":<an int cell>,"fields":[{"name":f,"from":Expr}]}'},
    {a: ADrop("l", XField("key")), doc: '{"a":"drop","list":<a list-of-rec cell>,"key":Expr}'},
    {a: APatch({root: "c", steps: []}, VInt(0)), doc: '{"a":"patch","path":Path,"to":Val}'},
    {a: AMove("a", "b", "k", null), doc: '{"a":"move","from":c,"to":c,"key":k}'}
  ];

  // The cell table: one row per origin a cell may state. A derived cell names
  // an expression instead of an init, so the row teaches the wire key `from`.
  static final CELLS: Array<{doc: String}> = [
    {doc: '{"id":"count","ty":Ty,"init":Val}'},
    {doc: '{"id":"tip","ty":Ty,"from":Expr}'}
  ];

  // The λ table, on the same terms as the node table. The wire-form λs only:
  // a collection λ carries a payload that readFn refuses, so teaching one
  // would invite a document the parser must reject.
  static final FNS: Array<{f: Fn, sig: String}> = [
    {f: FIdStr,    sig: "str  -> str"},
    {f: FUpper,    sig: "str  -> str"},
    {f: FShowInt,  sig: "int  -> str"},
    {f: FShowBool, sig: "bool -> str"},
    {f: FReadInt,  sig: "str  -> int"},
    {f: FCount,    sig: "list -> int"}
  ];

  // Rows rendered with the name derived, padded so the table reads as a table.
  public static function rows(): String {
    var out = new StringBuf();
    for (n in NODES) out.add('  ${pad(Ir.kindName(n.k), 8)}${n.doc}\n');
    return out.toString();
  }

  public static function acts(): String {
    var out = new StringBuf();
    for (a in ACTS) out.add('  ${a.doc}\n');
    return out.toString();
  }

  public static function cells(): String {
    var out = new StringBuf();
    for (c in CELLS) out.add('  ${c.doc}\n');
    return out.toString();
  }

  public static function fns(): String {
    var out = new StringBuf();
    for (i in 0...FNS.length) {
      if (i == 0) out.add('  Fn  '); else out.add('      ');
      out.add(pad('"${Ir.fnName(FNS[i].f)}"', 12));
      out.add(FNS[i].sig);
      out.add("\n");
    }
    return out.toString();
  }

  // The operator row, derived from the closed set Ir.bins holds.
  public static function ops(): String {
    return alt([for (b in Ir.bins) Ir.binName(b)]);
  }

  static function pad(s: String, w: Int): String {
    var out = s;
    while (out.length < w) out += " ";
    return out;
  }

  // Every wire-form name of a set, quoted, as an alternation.
  static function alt(names: Array<String>): String {
    return [for (n in names) '"$n"'].join(" | ");
  }

  // The system prompt. Every word of vocabulary here is a word the parser
  // accepts; a test asserts the text names every constructor of NodeKind, Fn,
  // ActionData and Ty, so adding a kind to the algebra and not to this string
  // fails the gate instead of silently producing documents the model cannot
  // write.
  public static function grammar(): String {
    return
'You emit one Valoric IR document: a single JSON object. No prose, no markdown fence.

The language is CLOSED. The keys and words below are the entire vocabulary. An
invented key is refused, and the refusal names its path.

DOCUMENT  {"v":0,"cells":[Cell],"edges":[Edge],"root":Node}

CELL — named state. An id matches [a-z][a-z0-9-]{0,63} and is unique.
${cells()}

  Ty   "int" | "str" | "bool"
       | {"t":"list","of":Ty}
       | {"t":"rec","fields":[{"name":"txt","ty":Ty}]}
  Val  3 | "hi" | true
       | {"t":"list","of":Ty,"items":[Val]}
       | {"t":"rec","fields":[{"k":"txt","v":Val}]}

  A cell states init or from, never both. init must hold exactly the cell\'s ty,
  and from must yield exactly the cell\'s ty. Composite nesting is at most ${Ir.MAX_DEPTH} deep.
  Numbers are integers only — there is no float.

NODE — the view tree. Every node carries {"id":..,"k":..} plus its kind\'s keys.
A child of stack, each or grid also carries "pos": an ascending string that
orders it among its siblings ("a0", "aG", "az", ...).

${rows()}
  Rank  ${alt([for (r in Ir.ranks) Ir.rankName(r)])}
  Cols  ${alt([for (c in Ir.cols) Ir.colsName(c)])}

EDGE — one live value into one slot. A text node owns the slot "text"; a button
owns "label". No other kind owns a slot, so no other kind may be an edge\'s dst.
  {"src":<a cell id> | ".<field>","fn":Fn,"dst":<a node id>,"slot":"text"|"label"}

  ".field" reads the current row, and is legal only inside an each.
${fns()}  The fn\'s input type must equal the source\'s type, and a slot accepts str.

ACT — what a button does.
${acts()}
  Expr  {"lit":Val} | {"cell":c} | {"field":f}
        {"op":Op,"l":Expr,"r":Expr}    two ints; "+" also joins two strs
        {"fn":Fn,"of":Expr}            a λ applied to one value
  Op    ${ops()}
  Path     {"root":<a cell>,"steps":[Step]}
  Step     {"k":"row","v":""}          the row the press came from
           {"k":"key","v":"i0"}        a named row
           {"k":"field","v":"done"}    a field of the value reached so far

LAWS the gate enforces. Satisfy them in the first proposal:
  - every node id is unique in the tree; every cell id is unique.
  - an edge\'s src names a real cell, or a field of the enclosing each\'s row;
    its dst names a real node that owns that slot.
  - each\'s src is a cell holding a list of records.
  - append issues the row\'s "key" itself from the int seq cell. Never author a
    "key" field. The record\'s remaining fields come from the operands, so a
    row built from an input reads {"cell":<that input\'s cell>}.
  - a row-relative act — a toggle whose path steps through {"k":"row"}, or a
    drop keyed {"field":"key"} — is legal only inside an each.
  - a text node whose content an edge supplies is authored with "content":"".

Build something a person would actually use: real labels, sensible initial
state, every control wired to an act. Emit the document and nothing else.';
  }

  // Worked examples are documents on disk that the kernel's own gates already
  // parse and round-trip. Prose examples drift from the parser the moment the
  // algebra moves; a corpus document cannot, because a test already reads it.
  public static function shots(paths: Array<String>): String {
    var out = new StringBuf();
    out.add("Documents in this language, each one valid:\n");
    for (p in paths) {
      out.add("\n");
      out.add(StringTools.trim(sys.io.File.getContent(p)));
      out.add("\n");
    }
    return out.toString();
  }

  // The prefix a part-sized document carries in the one corpus list. The list
  // itself is `tests.Parity.corpus()`, which is the only home the corpus has;
  // filtering it is what keeps a fifth section file a fifth shot with no edit
  // to this file. A literal path written here would be a second list, and the
  // gate greps for one.
  public static inline var SECT = "sect/";

  // The section shots, derived. Both the names and the directory are injectable
  // for the same reason `pick` injects its reader: the derivation is then
  // measurable without writing into the corpus a gate is reading.
  public static function sectPaths(?names: Array<String>, ?dir: String): Array<String> {
    var ns = names == null ? tests.Parity.corpus() : names;
    var d = dir == null ? tests.Parity.DIR : dir;
    return [for (n in ns) if (StringTools.startsWith(n, SECT)) '$d/$n.json'];
  }

  // The section ask. The standing document travels with the request, so the
  // proposal is a part measured against what is already there, and the answer is
  // one section welded onto that root — never a document that replaces it. The
  // shots are parts rather than whole applications, so the smallest unit the
  // proposer has ever seen is the unit it is being asked for.
  public static function sectAsk(host: String, want: String, ?paths: Array<String>): Array<Msg> {
    var ps = paths == null ? sectPaths() : paths;
    return [
      ({role: "system", content: grammar() + "\n\n" + shots(ps)} : Msg),
      ({role: "user", content:
        "This document already stands:\n\n" + StringTools.trim(host)
        + "\n\nEmit ONE section to be ADDED to it: a document whose root is a "
        + "single stack holding the part described below. It is appended to the "
        + "standing root as one more kid. It never replaces the document above, "
        + "never restates any part of it, and repeats none of its cell or node "
        + "ids.\n\nThe section: " + want} : Msg)
    ];
  }

  // Strips a markdown fence the response format is supposed to prevent and
  // sometimes does not. Total: text with no fence comes back unchanged, so this
  // is safe to run on every response.
  public static function unfence(s: String): String {
    var t = StringTools.trim(s);
    if (!StringTools.startsWith(t, "```")) return t;
    var nl = t.indexOf("\n");
    if (nl < 0) return t;
    var body = t.substr(nl + 1);
    var end = body.lastIndexOf("```");
    return StringTools.trim(end < 0 ? body : body.substr(0, end));
  }

  // The messages appended before a repair attempt. Two failures need two turns:
  // an invalid document is replayed with its pathed refusal so the model sees
  // exactly what the gate said, while a truncated one is not replayed at all —
  // echoing the body that overran the ceiling teaches the model to overrun it
  // again.
  public static function turns(why: String, last: String): Array<Msg> {
    if (why == "") return [];
    if (why.indexOf(CUT) >= 0) return [({
      role: "user",
      content: "That response was cut off at the token ceiling. Emit the whole "
        + "document again, more compactly: fewer initial items, same structure."
    } : Msg)];
    if (last == "") return [];
    return [
      ({role: "assistant", content: last} : Msg),
      ({
        role: "user",
        content: 'The document was refused at $why\nEmit the whole corrected document, nothing else.'
      } : Msg)
    ];
  }

  // choices[0].message.content, plus whether the stop reason was the ceiling.
  // A body that carries no choice is a transport failure, not a refusal.
  public static function content(body: String): Said {
    var d: Dynamic = haxe.Json.parse(body);
    var cs: Array<Dynamic> = d.choices;
    if (cs == null || cs.length == 0) throw "the response carries no choice";
    var c = cs[0];
    var txt = c.message == null ? null : c.message.content;
    return {
      text: txt == null ? "" : Std.string(txt),
      cut: Std.string(c.finish_reason) == "length"
    };
  }

  // The request body. Pure, so a test can assert the ceiling and the JSON mode
  // without a key.
  public static function ask(p: Provider, msgs: Array<Msg>): String {
    return haxe.Json.stringify({
      model: p.model,
      messages: [for (m in msgs) {role: m.role, content: m.content}],
      response_format: {type: "json_object"},
      temperature: TEMP,
      max_tokens: p.cap
    });
  }

  // Round trips this process has opened, counted at the one place that opens
  // them. An instrument rather than state: a test asserts it is still zero
  // after a keyless refusal, so "no network call was made" is a number instead
  // of a claim.
  public static var trips(default, null) = 0;

  // ---- imperative shell ----------------------------------------------------

  // The key, from the environment or the gitignored env file beside the tree.
  // Empty when absent, so a caller can skip rather than fail.
  public static function key(name: String): String {
    var e = Sys.getEnv(name);
    if (e != null && StringTools.trim(e) != "") return StringTools.trim(e);
    if (!sys.FileSystem.exists(".env.local")) return "";
    for (line in sys.io.File.getContent(".env.local").split("\n")) {
      var t = StringTools.trim(line);
      if (StringTools.startsWith(t, name + "=")) return StringTools.trim(t.substr(name.length + 1));
    }
    return "";
  }

  // The provider that answers, chosen by walking the registry's own order and
  // taking the first row whose key is present. The reader is injected so the
  // choice is testable without an environment; the default reads one.
  //
  // With no key anywhere the result is a refusal naming every variable that was
  // looked for, in the order they were looked for. It carries no provider, so
  // there is nothing for a caller to send to — the network is unreachable from
  // this branch by construction, not by discipline.
  public static function pick(?read: String->String): Picked {
    var get = read == null ? key : read;
    var looked: Array<String> = [];
    for (k in Reg.order()) {
      var e = Reg.env(k);
      looked.push(e);
      var v = get(e);
      if (v != null && StringTools.trim(v) != "") return PGot(Reg.of(k), StringTools.trim(v));
    }
    return PNone("no provider key is set: looked for " + looked.join(", "));
  }

  // Prompt to bytes with the provider chosen from the environment. The only
  // entry a caller needs: the keyless case returns before a provider exists.
  public static function made(prompt: String, shot: String, ?read: String->String, ?say: String->Void): Made {
    return switch pick(read) {
      case PNone(why): MFail(why);
      case PGot(p, k):
        if (say != null) say('provider ${Reg.name(p.kind)}  model ${p.model}');
        make(p, k, prompt, shot, say);
    };
  }

  // One round trip, waiting out rate limits rather than spending an attempt on
  // them. Blocking by construction: `Proposer` is synchronous, and this runs on
  // sys targets where haxe.Http blocks. The js target has no blocking HTTP, so
  // the face drives the same pure core through its own async loop.
  public static function post(p: Provider, k: String, msgs: Array<Msg>, ?say: String->Void): Said {
    var waited = 0;
    while (true) {
      trips++;
      var h = new haxe.Http(p.url);
      h.addHeader("Authorization", "Bearer " + k);
      h.addHeader("Content-Type", "application/json");
      h.setPostData(ask(p, msgs));

      var body: Null<String> = null;
      var code = 0;
      var err: Null<String> = null;
      h.onStatus = s -> code = s;
      h.onData = d -> body = d;
      h.onError = e -> err = e;
      h.request(true);

      if (code == 429 && waited < WAITS) {
        waited++;
        // Announced, because an unannounced multi-minute sleep is
        // indistinguishable from a hang.
        if (say != null) say('rate limited, waiting 15s (${waited}/${WAITS})');
        Sys.sleep(15);
        continue;
      }
      if (body == null) throw 'transport: ${err == null ? 'status $code' : err}';
      return content(body);
    }
  }

  // Prompt to bytes, through the kernel's own bound. One create call, then at
  // most two repairs driven by `Repair.parseWithRepair` — the budget lives in
  // the kernel, and this function cannot widen it.
  public static function make(p: Provider, k: String, prompt: String, shot: String, ?say: String->Void): Made {
    var msgs: Array<Msg> = [
      {role: "system", content: grammar() + "\n\n" + shot},
      {role: "user", content: 'Build an app for this request:\n\n$prompt'}
    ];
    var last = "";

    // One attempt: append the repair turns this failure calls for, ask, and
    // hand back bytes. Truncation returns the ceiling marker as the document
    // so the next parse refuses it and the next turn asks for something smaller.
    function attempt(why: String): String {
      for (m in turns(why, last)) msgs.push(m);
      var said = post(p, k, msgs, say);
      if (said.cut) { last = ""; return CUT; }
      last = unfence(said.text);
      return last;
    }

    var first = try attempt("") catch (e: Dynamic) return MFail(Std.string(e));
    if (say != null) say('proposed ${first.length} bytes');

    var fail: Null<String> = null;
    var propose: Proposer = (bytes, r) -> {
      if (say != null) say('refused at ${r.render()}');
      var why = bytes == CUT ? CUT : r.render();
      return try attempt(why) catch (e: Dynamic) { fail = Std.string(e); bytes; };
    };

    // The accepted App is serialized rather than the text the model typed, so
    // what is stored is canonical bytes: key order sorted, absent fields
    // absent. Whichever attempt won, the document is the parser's own.
    return switch Repair.parseWithRepair(first, propose) {
      case _ if (fail != null): MFail(fail);
      case RApp(a, tries): MApp(Ser.serializeApp(a), tries);
      case RTrail(trail): MTrail(trail);
    }
  }
}
