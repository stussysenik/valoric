package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;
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
    say('# board.json\n${Ser.serializeApp(parse("kernel/corpus/board.json"))}');
    say('# feed.json\n${Ser.serializeApp(parse("kernel/corpus/feed.json"))}');
    say('# gallery.json\n${Ser.serializeApp(parse("kernel/corpus/gallery.json"))}');
    say('# menu.json\n${Ser.serializeApp(parse("kernel/corpus/menu.json"))}');
    say('# todos.json\n${Ser.serializeApp(parse("kernel/corpus/todos.json"))}');

    say("--- refusals ---");
    for (line in refusals()) say(line);

    say("--- repair ---");
    for (line in repairs()) say(line);

    say("--- clock ---");
    say(Fix.replay());

    say("--- expr ---");
    for (line in exprRefusals()) say(line);
    say(Fix.stateBytes(Eval.init(Fix.tip())));

    say("--- trace ---");
    for (line in Trace.run()) say(line);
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
      case NEach(_, _) | NGrid(_, _, _) | NScreen(_, _):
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
