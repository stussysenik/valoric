package golem;

import kernel.ir.Ir;

// The interview front door. A person builds an application by answering fields;
// the answers are folded into a prompt the golem turns into an `App`. This file
// is the types and the seed only — no DOM, no network. Everything here is a
// pure function of its input, so it runs under `--interp` with no runtime.
//
// FieldKind is the one closed enum the intake owns. Its four constructors are
// the only shapes a question can take: free text, a pick from a fixed set, a
// bounded number, and the submit/drop action. The grammar's vocabulary is NOT
// a fifth kind — a field never asks for a raw `NodeKind`; it asks in a noun the
// person already knows and the grammar translates.
enum FieldKind {
  FText;
  FPick(opts: Array<String>);
  FNum(lo: Int, hi: Int);
  FDrop;
}

// One question. `name` is the noun the person sees (Face Law: ≤32 chars, no
// second person, no instruction, no IR vocabulary). `kind` decides the control.
// `val` is the current answer — "" until filled; for `FPick` it is the selected
// option. `id` is the stable handle the prompt is assembled from.
typedef Field = {
  id: String,
  name: String,
  kind: FieldKind,
  val: String
};

class Intake {
  // Face Law's chrome-string ceiling (CLAUDE.md). A noun longer than this is a
  // sentence, and a sentence is a tell, not a label.
  public static final MAX_CHARS = 32;

  // IR vocabulary must never reach a person's eyes. A name containing any of
  // these is a grammar leak, whatever the surrounding words.
  static final GRAMMAR = ["cell", "edge", "node", "slot", "stack"];

  // Prose tells. A tool labels and reports; it does not address, instruct, or
  // excuse itself to the person using it.
  static final PROSE = [
    "\\byou\\b", "\\byour\\b", "press the", "click", "\\berror\\b",
    "not built", "\\byet\\b", "coming soon", "will be", "so you can"
  ];

  // The closed lexicon: every word the grammar can speak. Derived from the
  // kernel's own emit functions over complete constructor sets, so it cannot
  // drift from the grammar — add a constructor to `Ir` and the exhaustive emit
  // switch breaks before the lexicon can rot. `Ir.fns` and `Ir.tys` are partial
  // (they omit project/sort/filter and list/rec), and NodeKind/ActionData have no
  // exposed array at all, so those four are enumerated by complete sample lists.
  static var LEXICON: Array<String> = buildLexicon();

  static function buildLexicon(): Array<String> {
    var words: Array<String> = [];
    for (d in Ir.dirs) words.push(Ir.dirName(d));
    for (c in Ir.cols) words.push(Ir.colsName(c));
    for (r in Ir.ranks) words.push(Ir.rankName(r));
    for (b in Ir.bins) words.push(Ir.binName(b));
    for (s in Ir.slots) words.push(Ir.slotName(s));
    for (r in Ir.roles) words.push(Ir.roleName(r));
    var kinds: Array<NodeKind> = [
      NStack(DV, Within, []),
      NText(""),
      NButton("", AIncr("x")),
      NInput("x", ""),
      NEach("x", []),
      NImg("", ""),
      NGrid(C2, Within, []),
      NScreen("x", []),
      NCheckout("", "x")
    ];
    for (k in kinds) words.push(Ir.kindName(k));
    var fns: Array<Fn> = [
      FIdStr, FUpper, FShowInt, FShowBool, FReadInt, FCount,
      FProject("x"), FSort("x", Up), FFilter({field: "x", to: XLit(VStr(""))})
    ];
    for (f in fns) words.push(Ir.fnName(f));
    var tys: Array<Ty> = [TInt, TStr, TBool, TList(TInt), TRec([{name: "k", ty: TStr}])];
    for (t in tys) words.push(Ir.tyName(t));
    var acts: Array<ActionData> = [
      ASet("x", VInt(0)),
      AToggle({root: "x", steps: []}),
      AIncr("x"),
      AAppend("x", "s", []),
      ADrop("x", XLit(VStr(""))),
      APatch({root: "x", steps: []}, VInt(0)),
      AMove("a", "b", "k", null)
    ];
    for (a in acts) words.push(Ir.actName(a));
    return words;
  }

  // A word the grammar can speak. Every `FPick` option must pass this, so the
  // form can never offer something the grammar cannot express.
  public static function isLexicon(word: String): Bool {
    for (w in LEXICON) if (w == word) return true;
    return false;
  }

  // Face Law on a single field name: a short noun, no IR vocabulary, no prose.
  public static function legalName(name: String): Bool {
    if (name.length == 0 || name.length > MAX_CHARS) return false;
    var lower = name.toLowerCase();
    for (g in GRAMMAR) if (lower.indexOf(g) > -1) return false;
    for (p in PROSE) {
      var re = new EReg(p, "i");
      if (re.match(lower)) return false;
    }
    return true;
  }

  // A field is legal when its name passes and, if it is a pick, every option is
  // a word the grammar speaks.
  public static function legalField(f: Field): Bool {
    if (!legalName(f.name)) return false;
    return switch f.kind {
      case FPick(opts):
        var ok = true;
        for (o in opts) if (!isLexicon(o)) ok = false;
        ok;
      case FText | FNum(_) | FDrop: true;
    }
  }

  // The whole set is legal when every field is.
  public static function legalFields(fields: Array<Field>): Bool {
    for (f in fields) if (!legalField(f)) return false;
    return true;
  }

  // The fixed opening question set — at most three fields, no network, no DOM.
  // Seeds generation with the three signals that matter before any answer: what
  // it should do, what it should track, and the top-level structure. The pick
  // offers only layouts the grammar names, so the first answer is already inside
  // the language.
  public static function first(): Array<Field> {
    return [
      {id: "goal", name: "Purpose", kind: FText, val: ""},
      {id: "entity", name: "Tracks", kind: FText, val: ""},
      {
        id: "structure", name: "Layout",
        kind: FPick(["stack", "grid", "each", "screen"]), val: "stack"
      },
    ];
  }
}
