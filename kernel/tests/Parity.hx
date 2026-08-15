package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;
import kernel.ir.Sect;
import kernel.ir.Repair;
import kernel.eval.Eval;

// The dual-target payload: serialization, every refusal rendering, and the
// scripted trace. Prints without Sys or file IO so the same class runs under
// C++, JS (node) and eval, and the shell compares the three byte streams.
class Parity {
  static function say(s: String): Void {
    #if js
      js.Syntax.code("process.stdout.write({0})", s + "\n");
    #else
      Sys.print(s + "\n");
    #end
  }

  static function main() {
    say("--- serialize ---");
    say(Ser.serializeApp(Fix.counter()));
    say(Ser.serializeApp(Fix.kitchen()));
    say(Ser.serializeApp(Fix.styled()));
    say(Ser.serializeApp(Fix.clock()));
    say(Ser.serializeApp(Fix.tip()));
    // A role on a kid, parsed and re-emitted: the optional key is written the
    // same way on every target, and absence stays the canonical form above.
    var roled = StringTools.replace(Ser.serializeApp(Fix.counter()), '"pos":"a0"}', '"pos":"a0","role":"head"}');
    say(switch Parse.parseApp(roled) {
      case PApp(a): Ser.serializeApp(a);
      case PRefusal(r): 'refused ${r.render()}';
    });

    say("--- generated corpus ---");
    var g = new Gen(12345);
    var acc = 0;
    for (i in 0...200) {
      var bytes = Ser.serializeApp(g.app());
      // one digest line instead of 200 apps: any drift shows up in the sum
      for (j in 0...bytes.length) acc = (acc * 31 + StringTools.fastCodeAt(bytes, j)) & 0x3FFFFFFF;
    }
    say('corpus digest $acc');

    say("--- corpus docs ---");
    for (n in corpus()) say('# ${n}.json\n${Ser.serializeApp(parse('$DIR/${n}.json'))}');

    say("--- refusals ---");
    for (line in refusals()) say(line);

    say("--- repair ---");
    for (line in repairs()) say(line);

    say("--- clock ---");
    say(Fix.replay());

    say("--- expr ---");
    for (line in exprRefusals()) say(line);
    say(Fix.stateBytes(Eval.init(Fix.tip())));

    say("--- sort ---");
    say(sorted());

    say("--- project ---");
    say(projected());

    say("--- weld ---");
    for (line in welds([])) say(line);

    say("--- weld order ---");
    for (line in orders()) say(line);

    say("--- trace ---");
    for (line in Trace.run()) say(line);
  }

  // A page grown one section at a time, and one weld that is refused. The
  // determinism claim about welding is asserted here rather than stated: every
  // position is computed and the three targets must agree on the bytes. The
  // section list is read from the corpus, so a fifth section changes this block
  // with no edit to it.
  static function welds(order: Array<String>): Array<String> {
    var names = ranked(order);
    var page = welded(names);
    var out = [Ser.serializeApp(page)];
    // The same section twice: its node ids are already standing, so the second
    // weld is refused by name and the page is unchanged.
    out.push(switch Sect.weld(page, parse('$DIR/${names[0]}.json'), 0) {
      case PApp(_): "ACCEPTED";
      case PRefusal(r): r.render();
    });
    return out;
  }

  // The sequence the 2026-08-02 demo narrates. It is a property of the page
  // being assembled, not of any document: an archetype states what parts an
  // application has, never what rank they take, so the sequence is the
  // caller's and lives at the call site.
  static final DEMO = ["sect/hero", "sect/feat", "sect/hours", "sect/foot"];

  // Two pages, and the band ids of each in position order. Corpus order first
  // — the page `--- weld ---` above serializes, so the two blocks cannot
  // disagree — then the demo's. A section the caller does not name is welded
  // after the ones it did, never dropped: a dropped section is a corpus
  // document that stops being gated, and `price` standing last in both lines
  // is that rule holding.
  // Each line carries the name of the sequence that produced it, so a golden
  // diff reads as the ordering law breaking rather than as two bare id lists.
  static function orders(): Array<String> {
    var seqs = [{name: "corpus", seq: ([]: Array<String>)}, {name: "demo", seq: DEMO}];
    return [for (o in seqs) '${o.name} ${bands(welded(ranked(o.seq)))}'];
  }

  // The caller's sequence first, in the sequence it gave, then whatever the
  // corpus holds that it did not name. A name outside the corpus ranks
  // nothing — the sequence states rank, it cannot state existence.
  static function ranked(order: Array<String>): Array<String> {
    var all = [for (n in corpus()) if (n.substr(0, 5) == "sect/") n];
    var out: Array<String> = [];
    for (n in order) if (all.indexOf(n) >= 0 && out.indexOf(n) < 0) out.push(n);
    for (n in all) if (out.indexOf(n) < 0) out.push(n);
    return out;
  }

  static function welded(names: Array<String>): App {
    var page: App = {v: 0, cells: [], edges: [],
      root: {id: "page", k: NStack(DV, Sections, [])}};
    for (n in names) {
      page = switch Sect.weld(page, parse('$DIR/$n.json'), 99) {
        case PApp(a): a;
        // A section that shares a node id with one already standing is refused
        // (hero and wp both carry "head"); the page is unchanged. The refusal
        // itself is proven by the deliberate double-weld in welds(), not by
        // crashing the demo — a fifth section changes this block with no edit.
        case PRefusal(r): page;
      }
    }
    return page;
  }

  // What a reader of the page sees top to bottom: the kids ordered by the
  // position each weld computed, never by the order they arrived in.
  static function bands(page: App): String {
    return switch page.root.k {
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids): {
        var ks = kids.copy();
        ks.sort((a, b) -> a.pos < b.pos ? -1 : (a.pos > b.pos ? 1 : 0));
        [for (e in ks) e.id].join(" ");
      }
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): "";
    }
  }

  // The corpus is one list with one home, and the home is the directory. Three
  // gate fixtures read it — this file, `tests.Emitted` and `tests.TestCorpus` —
  // so a document dropped into kernel/corpus/ is serialized here, emitted to
  // every registered target, and page-counted, with no list anywhere to keep in
  // step. Three hand-written renderings of this list disagreed the moment a
  // sixth document reached two of them.
  //
  // The read lives in this file because it is the only one of the three that
  // must compile for JS as well as for C++ and eval, and `sys.FileSystem` does
  // not exist on the JS target.
  public static final DIR = "kernel/corpus";

  // The read descends exactly one level, so a part-sized document in
  // kernel/corpus/sect/ is named `sect/hero` and reaches the same three
  // fixtures a whole document does. A second level is not read.
  //
  // `lang/` is under this directory and is not corpus: it holds locale bundles
  // for the served page (tasks/Pub.hx, tests.TestSite), which are not `App`
  // documents and parse to a refusal. Named here so the descent stays a rule
  // rather than a guess — see Q-sect-2 in openspec/changes/sect/NOTES.md, whose
  // repair is to move that directory out from under the corpus.
  static final NONDOC = ["lang"];

  public static function corpus(): Array<String> {
    var names = jsonNames(DIR, "");
    for (d in subdirs(DIR)) if (NONDOC.indexOf(d) < 0) for (n in jsonNames('$DIR/$d', '$d/')) names.push(n);
    // Directory order is the filesystem's and differs across targets and
    // machines; byte parity between cpp and js is a hard requirement, so the
    // order is stated here rather than inherited.
    names.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
    return names;
  }

  static function jsonNames(dir: String, prefix: String): Array<String> {
    var names: Array<String> = [];
    for (f in readDir(dir)) if (f.length > 5 && f.substr(-5) == ".json") names.push(prefix + f.substr(0, f.length - 5));
    return names;
  }

  static function subdirs(dir: String): Array<String> {
    var out: Array<String> = [];
    for (f in readDir(dir)) {
      #if js
        var isDir: Bool = js.Syntax.code("require('fs').statSync({0}).isDirectory()", '$dir/$f');
      #else
        var isDir = sys.FileSystem.isDirectory('$dir/$f');
      #end
      if (isDir) out.push(f);
    }
    return out;
  }

  static function readDir(dir: String): Array<String> {
    #if js
      return js.Syntax.code("require('fs').readdirSync({0})", dir);
    #else
      return sys.FileSystem.readDirectory(dir);
    #end
  }

  static function readFile(path: String): String {
    #if js
      return js.Syntax.code("require('fs').readFileSync({0}, 'utf-8')", path);
    #else
      return sys.io.File.getContent(path);
    #end
  }

  static function parse(path: String): App {
    return switch Parse.parseApp(readFile(path)) {
      case PApp(a): a;
      case PRefusal(r): throw 'corpus $path refused: ${r.render()}';
    }
  }

  static function refuse(bytes: String): String {
    return switch Parse.parseApp(bytes) {
      case PApp(_): "ACCEPTED";
      case PRefusal(r): '${r.gate == G1Shape ? "g1" : "g2"} ${r.render()}';
    }
  }

  static function refusals(): Array<String> {
    var out: Array<String> = [];
    var base = Ser.serializeApp(Fix.counter());

    // gate 1: shape
    out.push(refuse(""));
    out.push(refuse('{"cells":['));
    out.push(refuse("[]"));
    out.push(refuse(StringTools.replace(base, '{"cells":', '{"colour":"red","cells":')));
    out.push(refuse(StringTools.replace(base, '"content":"0",', '')));
    out.push(refuse(StringTools.replace(base, '"v":0', '"v":"0"')));
    out.push(refuse(StringTools.replace(base, '"init":0', '"init":1.5')));
    out.push(refuse(StringTools.replace(base, '"id":"count"', '"id":"Count"')));
    out.push(refuse(StringTools.replace(base, '"ty":"int"', '"ty":"float"')));
    out.push(refuse(StringTools.replace(base, '"gap":"within-group"', '"gap":"8"')));
    out.push(refuse(StringTools.replace(base, '"k":"text"', '"k":"table"')));
    out.push(refuse(StringTools.replace(base, '"a":"incr"', '"a":"reset"')));
    out.push(refuse(StringTools.replace(base, '"pos":"a0"}', '"pos":"a0","role":"headline"}')));
    out.push(refuse(StringTools.replace(base, '"pos":"a0"}', '"pos":"a0","role":"none"}')));

    // gate 2: meaning
    var dup = Fix.counter();
    dup.cells.push({id: "count", ty: TStr, init: VStr("x")});
    out.push(refuse(Ser.serializeApp(dup)));

    var mism = Fix.counter();
    mism.cells[0] = {id: "count", ty: TInt, init: VStr("0")};
    out.push(refuse(Ser.serializeApp(mism)));

    var dangling = Fix.counter();
    dangling.edges[0].src = SCell("missing");
    out.push(refuse(Ser.serializeApp(dangling)));

    var illTyped: App = {
      v: 0,
      cells: [{id: "name", ty: TStr, init: VStr("ada")}],
      edges: [{src: SCell("name"), fn: FShowInt, dst: "t", slot: SText}],
      root: {id: "t", k: NText("")}
    };
    out.push(refuse(Ser.serializeApp(illTyped)));

    var twoWriters = Fix.counter();
    twoWriters.edges.push({src: SCell("count"), fn: FShowInt, dst: "cnt", slot: SText});
    out.push(refuse(Ser.serializeApp(twoWriters)));

    var badSlot = Fix.counter();
    badSlot.edges[0].slot = SLabel;
    out.push(refuse(Ser.serializeApp(badSlot)));

    var noClockCell = Fix.clock();
    noClockCell.clock = "tick";
    out.push(refuse(Ser.serializeApp(noClockCell)));

    var strClock = Fix.clock();
    strClock.cells.push({id: "name", ty: TStr, init: VStr("x")});
    strClock.clock = "name";
    out.push(refuse(Ser.serializeApp(strClock)));

    var badInput = Fix.kitchen();
    switch badInput.root.k {
      case NStack(d, g, kids):
        kids[6] = {id: "in", pos: "b0", k: NInput("n", "type")};
        badInput.root.k = NStack(d, g, kids);
      case NEach(_, _) | NGrid(_, _, _) | NScreen(_, _) | NCheckout(_, _):
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _):
    }
    out.push(refuse(Ser.serializeApp(badInput)));

    var badVersion = Fix.counter();
    badVersion.v = 1;
    out.push(refuse(Ser.serializeApp(badVersion)));

    return out;
  }

  static function repairs(): Array<String> {
    var out: Array<String> = [];
    var base = Ser.serializeApp(Fix.counter());
    var drop: Proposer = (b, r) -> StringTools.replace(b, '"colour":"red",', "");
    var idle: Proposer = (b, r) -> b;

    for (pair in [
      {label: "valid", bytes: base, propose: drop},
      {label: "one key", bytes: StringTools.replace(base, '{"cells":', '{"colour":"red","cells":'), propose: drop},
      {label: "idle proposer", bytes: StringTools.replace(base, '{"cells":', '{"colour":"red","cells":'), propose: idle}
    ]) {
      out.push(switch Repair.parseWithRepair(pair.bytes, pair.propose) {
        case RApp(_, attempts): '${pair.label} ok $attempts';
        case RTrail(trail): '${pair.label} no ${[for (r in trail) r.render()].join(" | ")}';
      });
    }
    return out;
  }

  // A document that sorts, evaluated and written back through the one value
  // writer. This is the leg that holds the ordering rule to bytes: Array.sort
  // is a different algorithm with different stability on cpp and on js, so a
  // comparator that ever answered 0 for two distinct items would put this
  // block's two derived lists in a different order on each target and the
  // diff below would open. Ties (two rows sharing a title) and a field the
  // record does not carry are both present, since those are the two cases a
  // partial comparator gets away with in a single-target test.
  static function sorted(): String {
    var elem: Ty = TRec([{name: "key", ty: TStr}, {name: "rank", ty: TInt}, {name: "title", ty: TStr}]);
    var rows = [
      row("c", 2, "beta"), row("a", 1, "alpha"), row("d", 2, "beta"), row("b", 3, "gamma")
    ];
    var app: App = {
      v: 0,
      cells: [
        {id: "rows", ty: TList(elem), init: VList(elem, rows)},
        {id: "up", ty: TList(elem), from: XFn(FSort("title", Up), XCell("rows"))},
        {id: "down", ty: TList(elem), from: XFn(FSort("rank", Down), XCell("rows"))},
        {id: "gone", ty: TList(elem), from: XFn(FSort("colour", Up), XCell("rows"))}
      ],
      edges: [],
      root: {id: "t", k: NText("")}
    };
    var rt = Eval.init(app);
    // The derived values are placed as state so Ser renders them: a derived
    // cell states its origin, not its value, and this block exists to compare
    // the value.
    var out = Ir.copyApp(app);
    for (c in out.cells) if (c.from != null) {
      c.from = null;
      c.init = Eval.cellVal(rt, c.id);
    }
    return Ser.serializeApp(out);
  }

  // A document that projects, over the same rows. The leg this holds to bytes
  // is the element type: a projection answers a list of the field's type, not
  // of the source's, so the written value changes shape as well as content and
  // both targets must agree on it. Source order is kept, which is what makes a
  // projection free of the ordering rule the block above needs.
  static function projected(): String {
    var elem: Ty = TRec([{name: "key", ty: TStr}, {name: "rank", ty: TInt}, {name: "title", ty: TStr}]);
    var rows = [
      row("c", 2, "beta"), row("a", 1, "alpha"), row("d", 2, "beta"), row("b", 3, "gamma")
    ];
    var app: App = {
      v: 0,
      cells: [
        {id: "rows", ty: TList(elem), init: VList(elem, rows)},
        {id: "titles", ty: TList(TStr), from: XFn(FProject("title"), XCell("rows"))},
        {id: "ranks", ty: TList(TInt), from: XFn(FProject("rank"), XCell("rows"))}
      ],
      edges: [],
      root: {id: "t", k: NText("")}
    };
    var rt = Eval.init(app);
    var out = Ir.copyApp(app);
    for (c in out.cells) if (c.from != null) {
      c.from = null;
      c.init = Eval.cellVal(rt, c.id);
    }
    return Ser.serializeApp(out);
  }

  static function row(key: String, rank: Int, title: String): Val {
    var m = new Map<String, Val>();
    m.set("key", VStr(key));
    m.set("rank", VInt(rank));
    m.set("title", VStr(title));
    return VRec(m);
  }

  static function exprRefusals(): Array<String> {
    var out: Array<String> = [];
    var base = Ser.serializeApp(Fix.counter());

    // Mistyped operator: str - str
    var badSub: App = {
      v: 0, cells: [{id: "count", ty: TStr, init: VStr("x")},
        {id: "d", ty: TInt, from: XBin(BSub, XLit(VStr("a")), XLit(VStr("b")))}],
      edges: [], root: {id: "t", k: NText("")}
    };
    out.push(refuse(Ser.serializeApp(badSub)));

    // XFn with wrong input type: show-int on str
    var badFn: App = {
      v: 0, cells: [{id: "count", ty: TStr, init: VStr("x")},
        {id: "d", ty: TInt, from: XFn(FShowInt, XLit(VStr("hello")))}],
      edges: [], root: {id: "t", k: NText("")}
    };
    out.push(refuse(Ser.serializeApp(badFn)));

    // from type mismatch: str expression in int cell
    var badFrom = StringTools.replace(base, '{"id":"count","init":0,"ty":"int"}],',
      '{"id":"count","init":0,"ty":"int"},{"from":{"lit":"x"},"id":"d","ty":"int"}],');
    out.push(refuse(badFrom));

    // Derived-write refusal (first action on a derived cell)
    var derivedWrite: App = {
      v: 0,
      cells: [{id: "d", ty: TInt, from: XLit(VInt(0))}],
      edges: [],
      root: {id: "col", k: NStack(DV, Within, [
        {id: "cnt", pos: "a0", k: NText("x")},
        {id: "set", pos: "aG", k: NButton("set", ASet("d", VInt(1)))}
      ])}
    };
    out.push(refuse(Ser.serializeApp(derivedWrite)));

    // Self-cycle
    var selfCycle: App = {
      v: 0,
      cells: [{id: "d", ty: TInt, from: XCell("d")}],
      edges: [], root: {id: "t", k: NText("x")}
    };
    out.push(refuse(Ser.serializeApp(selfCycle)));

    // Three-cell cycle
    var threeCycle: App = {
      v: 0,
      cells: [
        {id: "a", ty: TInt, from: XCell("b")},
        {id: "b", ty: TInt, from: XCell("c")},
        {id: "c", ty: TInt, from: XCell("a")}
      ],
      edges: [], root: {id: "t", k: NText("x")}
    };
    out.push(refuse(Ser.serializeApp(threeCycle)));

    return out;
  }
}
