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
    deepCopy();
    refusalRender();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // sig and slotTy are total over their enums; the enum lists are complete,
  // so adding a constructor without extending them fails here.
  static function totality() {
    assert(Type.getEnumConstructs(Fn).length == Ir.fns.length, "Fn list complete");
    assert(Type.getEnumConstructs(Slot).length == Ir.slots.length, "Slot list complete");
    assert(Type.getEnumConstructs(Ty).length == Ir.tys.length, "Ty list complete");
    assert(Type.getEnumConstructs(Dir).length == Ir.dirs.length, "Dir list complete");
    assert(Type.getEnumConstructs(SpaceRank).length == Ir.ranks.length, "SpaceRank list complete");

    for (f in Ir.fns) assert(Ir.sig(f) != null, 'sig total: ${Ir.fnName(f)}');
    assert(Ir.sig(FIdStr).inn == TStr && Ir.sig(FIdStr).outt == TStr, "id-str: str->str");
    assert(Ir.sig(FUpper).inn == TStr && Ir.sig(FUpper).outt == TStr, "upper: str->str");
    assert(Ir.sig(FShowInt).inn == TInt && Ir.sig(FShowInt).outt == TStr, "show-int: int->str");
    assert(Ir.sig(FShowBool).inn == TBool && Ir.sig(FShowBool).outt == TStr, "show-bool: bool->str");

    // every λ output lands in some slot: slots are all str-typed
    for (s in Ir.slots) assert(Ir.slotTy(s) == TStr, 'slotTy total: ${Ir.slotName(s)}');

    assert(Ir.tyOf(VInt(1)) == TInt, "tyOf int");
    assert(Ir.tyOf(VStr("a")) == TStr, "tyOf str");
    assert(Ir.tyOf(VBool(true)) == TBool, "tyOf bool");
  }

  // sText -> nText, sLabel -> nButton, nothing else owns a slot
  static function ownership() {
    var kinds: Array<NodeKind> = [
      NStack(DV, Micro, cast []),
      NText("t"),
      NButton("b", AToggle("c")),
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
    assert(Ir.actName(AToggle("c")) == "toggle", "act name toggle");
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
      case NText(_) | NButton(_, _) | NInput(_, _): assert(false, "counter root is a stack");
    }
    b.cells[0].init = VInt(99);
    b.cells[0].ty = TStr;
    b.edges[0].slot = SLabel;
    b.root.id = "other";

    switch a.root.k {
      case NStack(dir, gap, kids):
        assert(kids.length == 2, 'original keeps 2 kids, got ${kids.length}');
        assert(dir == DV && gap == Within, "original stack fields intact");
      case NText(_) | NButton(_, _) | NInput(_, _): assert(false, "counter root is a stack");
    }
    assert(Type.enumEq(a.cells[0].init, VInt(0)), "original cell init intact");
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
          case NStack(_, _, _) | NButton(_, _) | NInput(_, _): assert(false, "kid 0 is text");
        }
      case [_, _]: assert(false, "both roots are stacks");
    }
  }

  static function refusalRender() {
    var r: Refusal = {gate: G1Shape, path: "root.kids[1].colour", msg: 'unknown key "colour"'};
    assert(r.render() == 'root.kids[1].colour: unknown key "colour"', 'refusal renders "path: msg", got ${r.render()}');
  }
}
