package tests;

import kernel.ir.Ir;

class TestIr {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    totality();
    ownership();
    wireNames();
    rankLattice();
    paths();
    fractional();
    valEquality();
    typingRules();
    deepCopy();
    refusalRender();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // sig and slotTy are total over their enums; the enum lists are complete,
  // so adding a constructor without extending them fails here.
  static function totality() {
    // fns is the wire list: the three payload-carrying λs have no single-word
    // form, so they are named by EVERY_FN instead.
    assert(Type.getEnumConstructs(Fn).length == Ir.fns.length + 3,
      "Fn list complete (project, sort, filter carry payloads)");
    assert(Type.getEnumConstructs(Slot).length == Ir.slots.length, "Slot list complete");
    assert(Type.getEnumConstructs(Ty).length == Ir.tys.length + 2, "Ty list complete (TList, TRec added)");
    assert(Type.getEnumConstructs(Dir).length == Ir.dirs.length, "Dir list complete");
    // The path grammar is exactly two steps; a positional one would show here
    // and would break stepName's exhaustive switch (tests.neg.NegStep).
    assert(Type.getEnumConstructs(Step).join(",") == "PKey,PField,PRow", "Step is key, field and row only");
    assert(Type.getEnumConstructs(SpaceRank).length == Ir.ranks.length, "SpaceRank list complete");

    // check is total: every λ against every representative type answers with
    // an output type or a refusal, and no combination throws.
    var answered = 0;
    for (f in EVERY_FN) for (t in REPS) {
      switch Ir.check(f, t) {
        case COk(_) | CRefusal(_): answered++;
      }
    }
    assert(answered == EVERY_FN.length * REPS.length,
      'check total: ${EVERY_FN.length} λs x ${REPS.length} types, answered $answered');

    assert(out(Ir.check(FIdStr, TStr)) == "str", "id-str: str->str");
    assert(out(Ir.check(FUpper, TStr)) == "str", "upper: str->str");
    assert(out(Ir.check(FShowInt, TInt)) == "str", "show-int: int->str");
    assert(out(Ir.check(FShowBool, TBool)) == "str", "show-bool: bool->str");
    assert(why(Ir.check(FShowInt, TStr)) == "show-int wants an int source",
      'show-int on a str refuses, got ${why(Ir.check(FShowInt, TStr))}');

    // every λ output lands in some slot: slots are all str-typed
    for (s in Ir.slots) assert(Ir.slotTy(s) == TStr, 'slotTy total: ${Ir.slotName(s)}');

    assert(Ir.tyOf(VInt(1)) == TInt, "tyOf int");
    assert(Ir.tyOf(VStr("a")) == TStr, "tyOf str");
    assert(Ir.tyOf(VBool(true)) == TBool, "tyOf bool");
  }

  static final ELEM: Ty = TRec([{name: "key", ty: TStr}, {name: "title", ty: TStr}]);
  static final TODO: Ty = TRec([{name: "done", ty: TBool}, {name: "key", ty: TStr}, {name: "title", ty: TStr}]);

  // One λ per constructor and one type per shape: their product is the
  // exhaustiveness surface check must answer over.
  static final EVERY_FN: Array<Fn> = [
    FIdStr, FUpper, FShowInt, FShowBool, FCount,
    FProject("title"), FSort("title", Up), FFilter({field: "done", to: OLit(VBool(true))})
  ];
  static final REPS: Array<Ty> = [TInt, TStr, TBool, TList(TStr), TList(TODO), TODO];

  static function out(c: Checked): String {
    return switch c { case COk(t): Ir.tyName(t); case CRefusal(m): 'refused: $m'; }
  }

  static function why(c: Checked): String {
    return switch c { case COk(t): 'accepted: ${Ir.tyName(t)}'; case CRefusal(m): m; }
  }

  static function item(k: String, title: String): Val {
    var m = new Map<String, Val>();
    m.set("key", VStr(k));
    m.set("title", VStr(title));
    return VRec(m);
  }

  static function title(v: Null<Val>): String {
    if (v == null) return "<none>";
    return switch v { case VStr(s): s; case _: "<not a str>"; }
  }

  // Resolution is a lookup by identity: absent means none, never a neighbour.
  static function paths() {
    var full: Val = VList(ELEM, [item("a", "1"), item("b", "2"), item("c", "3")]);
    var to = [PKey("c"), PField("title")];
    assert(title(Ir.resolve(full, to)) == "3", 'key c resolves, got ${title(Ir.resolve(full, to))}');

    // the same address after an unrelated item is dropped
    var dropped: Val = VList(ELEM, [item("b", "2"), item("c", "3")]);
    assert(title(Ir.resolve(dropped, to)) == "3", "the address survives a drop of another item");

    assert(Ir.resolve(full, [PKey("zz")]) == null, "an absent key resolves to none");
    assert(Ir.resolve(full, [PKey("zz"), PField("title")]) == null, "a step past none stays none");
    assert(Ir.resolve(item("a", "1"), [PField("colour")]) == null, "an absent field resolves to none");
    assert(Ir.resolve(VInt(1), [PKey("a")]) == null, "a key step off a scalar resolves to none");
    assert(Ir.resolve(full, [PField("a")]) == null, "a field step off a list resolves to none");
    assert(title(Ir.resolve(full, [])) == "<not a str>", "an empty path resolves to the value itself");
  }

  // The fractional index algebra: mid answers between, append and prepend at
  // the edges, and returns an endpoint when digit precision is exhausted —
  // the caller's signal to spread the parent's children afresh.
  static function fractional() {
    var m = Ir.mid("a0", "az");
    assert(m > "a0" && m < "az", 'mid a0/az lands between, got $m');
    var r = Ir.mid("a0", "aG");
    assert(r > "a0" && r < "aG", 'mid a0/aG lands between (reorder scenario), got $r');
    var w = Ir.mid("a", "a5");
    assert(w > "a" && w < "a5", 'mid over unequal lengths lands between, got $w');

    assert(Ir.mid("az", "") == "az5", 'append is a + "5", got ${Ir.mid("az", "")}');
    assert(Ir.mid("", "") == "5", 'first child of an empty stack, got ${Ir.mid("", "")}');

    var p = Ir.mid("", "a0");
    assert(p != "" && p < "a0", 'prepend lands below, got $p');
    assert(Ir.mid("", "aG") == "I8", 'prepend is floor of b/2, got ${Ir.mid("", "aG")}');

    // exhaustion: an endpoint comes back, never an out-of-range invention
    assert(Ir.mid("a", "b") == "a", 'adjacent digits exhaust, got ${Ir.mid("a", "b")}');
    assert(Ir.mid("", "0") == "0", 'no room below the lowest digit, got ${Ir.mid("", "0")}');
    assert(Ir.mid("a", "a0") == "a0", 'nothing sits between "a" and "a0", got ${Ir.mid("a", "a0")}');

    // rebalance: spread hands out fresh evenly spaced positions with room
    for (n in [1, 2, 3, 8, 40]) {
      var s = Ir.spread(n);
      assert(s.length == n, 'spread($n) yields $n positions, got ${s.length}');
      var roomy = true;
      for (i in 0...n - 1) {
        var between = Ir.mid(s[i], s[i + 1]);
        if (!(s[i] < s[i + 1] && between > s[i] && between < s[i + 1])) roomy = false;
      }
      assert(roomy, 'spread($n) ascends with room between neighbours');
      assert(Ir.mid("", s[0]) < s[0] && Ir.mid(s[n - 1], "") > s[n - 1],
        'spread($n) leaves room at both edges');
    }
  }

  // sText -> nText, sLabel -> nButton, nothing else owns a slot
  static function ownership() {
    var kinds: Array<NodeKind> = [
      NStack(DV, Micro, cast []),
      NText("t"),
      NButton("b", AToggle({root: "c", steps: []})),
      NInput("c", "p")
    ];
    var owned = 0;
    for (k in kinds) for (s in Ir.slots) if (Ir.ownsSlot(k, s)) owned++;
    assert(owned == 2, 'exactly 2 (kind, slot) pairs own a slot, got $owned');
    assert(Ir.ownsSlot(NText("t"), SText), "text owns text slot");
    assert(Ir.ownsSlot(NButton("b", AIncr("c")), SLabel), "button owns label slot");
    assert(!Ir.ownsSlot(NText("t"), SLabel), "text does not own label");
    assert(!Ir.ownsSlot(NButton("b", AIncr("c")), SText), "button does not own text");
  }

  static function wireNames() {
    for (d in Ir.dirs) assert(Ir.readDir(Ir.dirName(d)) == d, 'dir round-trip ${Ir.dirName(d)}');
    for (r in Ir.ranks) assert(Ir.readRank(Ir.rankName(r)) == r, 'rank round-trip ${Ir.rankName(r)}');
    for (t in Ir.tys) assert(Ir.readTy(Ir.tyName(t)) == t, 'ty round-trip ${Ir.tyName(t)}');
    for (f in Ir.fns) assert(Ir.readFn(Ir.fnName(f)) == f, 'fn round-trip ${Ir.fnName(f)}');
    for (s in Ir.slots) assert(Ir.readSlot(Ir.slotName(s)) == s, 'slot round-trip ${Ir.slotName(s)}');

    assert(Ir.readDir("horizontal") == null, "unknown dir is null, never defaulted");
    assert(Ir.readRank("8") == null, "numeric gap is not a rank");
    assert(Ir.readTy("float") == null, "float is not a ty");
    assert(Ir.readFn("eval") == null, "unknown fn is null");
    assert(Ir.readSlot("content") == null, "unknown slot is null");

    assert(Ir.kindName(NStack(DH, Page, [])) == "stack", "kind name stack");
    assert(Ir.kindName(NText("x")) == "text", "kind name text");
    assert(Ir.kindName(NButton("x", AIncr("c"))) == "button", "kind name button");
    assert(Ir.kindName(NInput("c", "p")) == "input", "kind name input");
    assert(Ir.actName(ASet("c", VInt(1))) == "set", "act name set");
    assert(Ir.actName(AToggle({root: "c", steps: []})) == "toggle", "act name toggle");
    assert(Ir.actName(AIncr("c")) == "incr", "act name incr");
  }

  // SpaceRank names ARE the ds space ranks; gaps are never numbers
  static function rankLattice() {
    var path = "ds/tokens.json";
    if (!sys.FileSystem.exists(path)) {
      Sys.println("NOT PROVEN: space-rank names vs ds/tokens.json (file not present)");
      return;
    }
    var space: Dynamic = Reflect.field(haxe.Json.parse(sys.io.File.getContent(path)), "space");
    var keys = [for (k in Reflect.fields(space)) if (k != "unit") k];
    var names = [for (r in Ir.ranks) Ir.rankName(r)];
    keys.sort(Reflect.compare);
    names.sort(Reflect.compare);
    assert(keys.join(",") == names.join(","), 'rank set equality: ds=${keys.join(",")} ir=${names.join(",")}');
  }

  // No internal reference escapes: mutating a copy cannot reach the original
  static function deepCopy() {
    var a = Fix.counter();
    var b = Ir.copyApp(a);
    switch b.root.k {
      case NStack(_, _, kids): kids.push({id: "extra", pos: "zz", k: NText("x")});
      case NEach(_, _):
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _): assert(false, "counter root is a stack");
      case NGrid(_, _, _) | NScreen(_, _): assert(false, "counter root is a stack");
    }
    b.cells[0].init = VInt(99);
    b.cells[0].ty = TStr;
    b.edges[0].slot = SLabel;
    b.root.id = "other";

    switch a.root.k {
      case NStack(dir, gap, kids):
        assert(kids.length == 2, 'original keeps 2 kids, got ${kids.length}');
        assert(dir == DV && gap == Within, "original stack fields intact");
      case NEach(_, _): assert(false, "counter root is a stack");
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _): assert(false, "counter root is a stack");
      case NGrid(_, _, _) | NScreen(_, _): assert(false, "counter root is a stack");
    }
    assert(Ir.eqVal(a.cells[0].init, VInt(0)), "original cell init intact");
    assert(a.cells[0].ty == TInt, "original cell ty intact");
    assert(a.edges[0].slot == SText, "original edge slot intact");
    assert((a.root.id : String) == "col", "original root id intact");

    // deep copy reaches nested kids
    var c = Ir.copyApp(a);
    switch [a.root.k, c.root.k] {
      case [NStack(_, _, ak), NStack(_, _, ck)]:
        ck[0].k = NText("mutated");
        switch ak[0].k {
          case NText(content): assert(content == "0", 'nested kid intact, got $content');
          case NStack(_, _, _) | NButton(_, _) | NInput(_, _) | NEach(_, _) | NImg(_, _) | NGrid(_, _, _) | NScreen(_, _): assert(false, "kid 0 is text");
        }
      case [_, _]: assert(false, "both roots are stacks");
    }

    // deep copy of VList/VRec: mutating the copy leaves the original intact
    var fields = new Map<String, Val>();
    fields.set("title", VStr("original"));
    var rec: Val = VRec(fields);
    var inner: Val = VList(TRec([{name:"title", ty:TStr}]), [rec]);
    var orig: Val = VList(TRec([{name:"title", ty:TStr}]), [VInt(1), VStr("s"), VBool(false), inner]);
    var dup = Ir.copyVal(orig);
    switch dup {
      case VList(_, items):
        switch items[3] {
          case VList(_, sub): switch sub[0] {
            case VRec(f): f.set("title", VStr("mutated"));
            case VInt(_) | VStr(_) | VBool(_) | VList(_, _):
          }
          case VInt(_) | VStr(_) | VBool(_) | VRec(_):
        }
      case VInt(_) | VStr(_) | VBool(_) | VRec(_):
    }
    switch orig {
      case VList(_, items):
        switch items[3] {
          case VList(_, sub): switch sub[0] {
            case VRec(f):
              var t = f.get("title");
              assert(t != null, "original VRec field present after copy mutation");
              switch t {
                case VStr(s): assert(s == "original", 'original VRec field intact, got $s');
                case VInt(_) | VBool(_) | VList(_, _) | VRec(_): assert(false, "title field is a string");
              }
            case VInt(_) | VStr(_) | VBool(_) | VList(_, _): assert(false, "sub[0] is VRec");
          }
          case VInt(_) | VStr(_) | VBool(_) | VRec(_): assert(false, "item 3 is VList");
        }
      case VInt(_) | VStr(_) | VBool(_) | VRec(_): assert(false, "orig is VList");
    }
  }

  // Equality over composites is structural. Type.enumEq answers by reference
  // here and returns false for both of the first two cases.
  static function valEquality() {
    var l1: Val = VList(ELEM, [item("a", "1"), item("b", "2")]);
    var l2: Val = VList(ELEM, [item("a", "1"), item("b", "2")]);
    assert(Ir.eqVal(l1, l2), "two separately built equal lists are equal");
    assert(Ir.eqVal(item("a", "1"), item("a", "1")), "two separately built equal records are equal");

    assert(!Ir.eqVal(l1, VList(ELEM, [item("a", "1")])), "a shorter list is not equal");
    assert(!Ir.eqVal(l1, VList(ELEM, [item("a", "1"), item("b", "9")])), "a changed field breaks equality");
    assert(!Ir.eqVal(l1, VList(TRec([{name: "key", ty: TStr}]), [])), "a different element type breaks equality");
    var wide = new Map<String, Val>();
    wide.set("key", VStr("a"));
    wide.set("title", VStr("1"));
    wide.set("done", VBool(false));
    assert(!Ir.eqVal(item("a", "1"), VRec(wide)), "an extra field breaks equality");
    assert(!Ir.eqVal(VRec(wide), item("a", "1")), "a missing field breaks equality, either way round");

    assert(Ir.eqVal(VInt(1), VInt(1)) && !Ir.eqVal(VInt(1), VInt(2)), "scalars keep their answer");
    assert(!Ir.eqVal(VInt(1), VStr("1")), "an int is not the string that shows it");
    assert(Ir.eqVal(null, null), "none equals none");
    assert(!Ir.eqVal(null, VInt(0)), "none is not a value");

    // The bound is real: four composites compare, five refuse.
    assert(Ir.eqVal(nest(4), nest(4)), "a value at MAX_DEPTH compares");
    var threw = false;
    try Ir.eqVal(nest(5), nest(5)) catch (e: String) threw = true;
    assert(threw, "a value past MAX_DEPTH refuses rather than recurses");
  }

  // n composite constructors on one path, innermost holding a scalar.
  static function nest(n: Int): Val {
    var v: Val = VInt(0);
    var t: Ty = TInt;
    for (_ in 0...n) { v = VList(t, [v]); t = TList(t); }
    return v;
  }

  // The output type of a collection λ is a function of its input type, so the
  // rule is stated as a check, not a fixed signature.
  static function typingRules() {
    assert(out(Ir.check(FCount, TList(TStr))) == "int", "count over a list of str is int");
    assert(out(Ir.check(FCount, TList(TODO))) == "int", "count over a list of records is int");
    assert(why(Ir.check(FCount, TInt)) == "count wants a list source", "count over an int refuses");

    assert(out(Ir.check(FProject("title"), TList(TODO))) == "list", "project yields a list");
    switch Ir.check(FProject("done"), TList(TODO)) {
      case COk(t): assert(Ir.eqTy(t, TList(TBool)), 'project done yields a list of bool, got ${Ir.tyName(t)}');
      case CRefusal(m): assert(false, 'project done refused: $m');
    }
    assert(why(Ir.check(FProject("colour"), TList(TODO)))
      == 'project "colour" is absent, the record carries "done", "key", "title"',
      'project of an absent field names it and the record, got ${why(Ir.check(FProject("colour"), TList(TODO)))}');
    assert(why(Ir.check(FProject("title"), TList(TStr))) == "project wants a list of records source",
      "project over a list of scalars refuses");

    switch Ir.check(FSort("title", Down), TList(TODO)) {
      case COk(t): assert(Ir.eqTy(t, TList(TODO)), "sort keeps the list type");
      case CRefusal(m): assert(false, 'sort refused: $m');
    }
    assert(why(Ir.check(FSort("colour", Up), TList(TODO)))
      == 'sort "colour" is absent, the record carries "done", "key", "title"', "sort of an absent field refuses");

    var pred: Pred = {field: "done", to: OLit(VBool(true))};
    switch Ir.check(FFilter(pred), TList(TODO)) {
      case COk(t): assert(Ir.eqTy(t, TList(TODO)), "filter keeps the list type");
      case CRefusal(m): assert(false, 'filter refused: $m');
    }
    assert(why(Ir.check(FFilter({field: "colour", to: OLit(VBool(true))}), TList(TODO)))
      == 'filter "colour" is absent, the record carries "done", "key", "title"',
      "a predicate over an absent field refuses");
    assert(why(Ir.check(FFilter({field: "done", to: OLit(VStr("yes"))}), TList(TODO)))
      == 'filter "done" is bool, the literal holds str', "a predicate literal of the wrong type refuses");
    switch Ir.check(FFilter({field: "done", to: OCell("q")}), TList(TODO)) {
      case COk(_): assert(true, "a cell operand types at gate 2");
      case CRefusal(m): assert(false, 'cell operand refused: $m');
    }

    sorting();
  }

  // Stable: items the field cannot distinguish keep their authored order.
  static function sorting() {
    var items = [todo("c", "b", false), todo("a", "a", false), todo("b", "b", true)];
    var up = Ir.sortItems(items, "title", Up);
    assert(keys(up) == "a,c,b", 'sort up is stable on ties, got ${keys(up)}');
    var down = Ir.sortItems(items, "title", Down);
    assert(keys(down) == "c,b,a", 'sort down reverses the field, ties held, got ${keys(down)}');
    assert(keys(items) == "c,a,b", "sorting leaves the authored list alone");
    assert(keys(Ir.sortItems([], "title", Up)) == "", "an empty list sorts to an empty list");
    assert(keys(Ir.sortItems(items, "colour", Up)) == "c,a,b", "an absent field distinguishes nothing");
  }

  static function todo(k: String, title: String, done: Bool): Val {
    var m = new Map<String, Val>();
    m.set("done", VBool(done));
    m.set("key", VStr(k));
    m.set("title", VStr(title));
    return VRec(m);
  }

  static function keys(items: Array<Val>): String {
    return [for (v in items) switch Ir.resolve(v, [PField("key")]) {
      case VStr(s): s;
      case _: "?";
    }].join(",");
  }

  static function refusalRender() {
    var r: Refusal = {gate: G1Shape, path: "root.kids[1].colour", msg: 'unknown key "colour"'};
    assert(r.render() == 'root.kids[1].colour: unknown key "colour"', 'refusal renders "path: msg", got ${r.render()}');
  }
}
