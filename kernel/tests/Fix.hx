package tests;

import haxe.ds.Option;
import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.eval.Eval;
import kernel.scale.Scale;

// Shared fixtures. The counter app is the golden app of the spec.
class Fix {
  public static function counter(): App {
    return {
      v: 0,
      cells: [{id: "count", ty: TInt, init: VInt(0)}],
      edges: [{src: SCell("count"), fn: FShowInt, dst: "cnt", slot: SText}],
      root: {
        id: "col",
        k: NStack(DV, Within, [
          {id: "cnt", pos: "a0", k: NText("0")},
          {id: "inc", pos: "aG", k: NButton("+1", AIncr("count"))}
        ])
      }
    };
  }

  // The motion fixture. `t` is the clock and one text node reads it, so
  // exactly one node is motion-carrying; `count` is an unrelated int with no
  // edge from the clock, which is what the passage of time must never touch.
  public static function clock(): App {
    return {
      v: 0,
      cells: [
        {id: "count", ty: TInt, init: VInt(0)},
        {id: "t", ty: TInt, init: VInt(0)}
      ],
      edges: [{src: SCell("t"), fn: FShowInt, dst: "ms", slot: SText}],
      root: {
        id: "col",
        k: NStack(DV, Within, [
          {id: "ms", pos: "a0", k: NText("0")},
          {id: "inc", pos: "aG", k: NButton("+1", AIncr("count"))}
        ])
      },
      clock: "t"
    };
  }

  // The recorded delta sequence in milliseconds. Time enters as data the
  // caller hands over, so a replay is a re-read of this array and nothing
  // under kernel/ ever asks the machine what time it is.
  public static var deltas: Array<Int> = [16, 16, 17, 16, 33, 16];

  // One advance: a single cell write through the pulse the kernel already
  // performs, never a second entry point.
  public static function tick(rt: Rt, dt: Int): Rt {
    var id: CellId = rt.app.clock;
    var now = switch Eval.cellVal(rt, id) { case VInt(n): n; case _: 0; };
    return switch Eval.pulse(rt, [{cell: id, val: VInt(now + dt)}]) {
      case SOk(next): next;
      // pulse never steps to a checkout — only press does — so this arm is
      // unreachable. It stays because Stepped is closed and a total switch is
      // the gate that proves the clock can never land on a payment step.
      case SCheckout(_): throw 'clock stepped to checkout';
      case SRefusal(r): throw 'clock refused: ${r.render()}';
    }
  }

  // The document with its cells at their current values: canonical bytes to
  // compare one run against another, since Rt holds values apart from the
  // document it was built from.
  public static function stateBytes(rt: Rt): String {
    var a = Ir.copyApp(rt.app);
    // A derived cell's value is not state: it is a function of the cells that
    // are, so writing it back would state two origins and gate 1 would refuse
    // the bytes this function exists to compare.
    for (c in a.cells) if (c.from == null) c.init = Eval.cellVal(rt, c.id);
    return Ser.serializeApp(a);
  }

  public static function replay(): String {
    var rt = Eval.init(clock());
    for (dt in deltas) rt = tick(rt, dt);
    return stateBytes(rt);
  }

  // The tip calculator: a living document that computes. The input writes bill,
  // and the derived cells follow: tip = read-int(bill) * rate / 100, composed
  // into a label by concatenation.
  public static function tip(): App {
    return {
      v: 0,
      cells: [
        {id: "bill", ty: TStr, init: VStr("0")},
        {id: "rate", ty: TInt, init: VInt(15)},
        {id: "tip", ty: TInt, from: XBin(BDiv, XBin(BMul, XFn(FReadInt, XCell("bill")), XCell("rate")), XLit(VInt(100)))},
        {id: "label", ty: TStr, from: XBin(BAdd, XFn(FShowInt, XCell("tip")), XLit(VStr(" (15%)")))}
      ],
      edges: [
        {src: SCell("tip"), fn: FShowInt, dst: "tip-val", slot: SText},
        {src: SCell("label"), fn: FIdStr, dst: "tip-label", slot: SText}
      ],
      root: {
        id: "col",
        k: NStack(DV, Within, [
          {id: "tip-label", pos: "a0", k: NText("0 (15%)")},
          {id: "tip-val", pos: "aG", k: NText("0")},
          {id: "inp", pos: "az", k: NInput("bill", "bill")}
        ])
      }
    };
  }

  // A creation wearing its own colour: the palette change's artefact. Input,
  // append, per-row toggle and drop, every surface tinted from the ramps and
  // no chrome semantic anywhere in it, which is the point. The header carries
  // no live count: FCount yields int and the text slot wants str, and an edge
  // carries one fn, so a count cannot reach a label (palette NOTES).
  public static function tracker(): App {
    var item: Ty = TRec([{name: "done", ty: TBool}, {name: "key", ty: TStr}, {name: "txt", ty: TStr}]);
    return {
      v: 0,
      cells: [
        {id: "habits", ty: TList(item), init: VList(item, [])},
        {id: "draft", ty: TStr, init: VStr("")},
        {id: "seq", ty: TInt, init: VInt(0)}
      ],
      edges: [
        {src: SField("txt"), fn: FIdStr, dst: "name", slot: SText},
        {src: SField("done"), fn: FShowBool, dst: "mark", slot: SLabel}
      ],
      root: {
        id: "app",
        k: NStack(DV, Between, [
          {id: "head", pos: "a0", k: NStack(DH, Within, [
            {id: "title", pos: "a0", k: NText("Habits"), role: RHead,
              style: {fg: Some(PPaper(Pa0)), step: Some(Ts3)}},
            {id: "tally", pos: "aG", k: NText("Today"), role: RNote,
              style: {fg: Some(PBlue(Bl20)), step: Some(Ts1)}}
          ]), style: {bg: Some(PBlue(Bl70)), pad: Some(GroupPad), radius: Some(RaM)}},
          {id: "new", pos: "aG", k: NInput("draft", "Habit"),
            style: {bg: Some(PPaper(Pa0)), fg: Some(PInk(Ik100)), pad: Some(Within), radius: Some(RaS)}},
          {id: "add", pos: "aV", k: NButton("Add", AAppend("habits", "seq", [{name: "txt", from: XCell("draft")}])),
            style: {bg: Some(PGreen(Gr60)), fg: Some(PPaper(Pa0)), pad: Some(Within),
                    radius: Some(RaS), motion: Some(MoFast), step: Some(Ts1)}},
          {id: "list", pos: "az", k: NEach("habits", [
            {id: "row", pos: "a0", k: NStack(DH, Inline, [
              {id: "name", pos: "a0", k: NText(""),
                style: {fg: Some(PInk(Ik100)), step: Some(Ts0)}},
              {id: "mark", pos: "aG", k: NButton("", AToggle({root: "habits", steps: [PRow, PField("done")]})),
                style: {bg: Some(PAmber(Am20)), fg: Some(PAmber(Am70)), pad: Some(Inline), radius: Some(RaFull)}},
              {id: "del", pos: "az", k: NButton("Drop", ADrop("habits", XField("key"))),
                style: {fg: Some(PRed(Rd60)), pad: Some(Inline), step: Some(TsM1)}}
            ]), role: RItem, style: {bg: Some(PPaper(Pa0)), pad: Some(Within), radius: Some(RaS)}}
          ])}
        ]),
        style: {bg: Some(PPaper(Pa20)), pad: Some(Sections)}
      }
    };
  }

  // The golden counter app with every style prop exercised once — the styled
  // golden doc of the scale spec.
  public static function styled(): App {
    return {
      v: 0,
      cells: [{id: "count", ty: TInt, init: VInt(0)}],
      edges: [{src: SCell("count"), fn: FShowInt, dst: "cnt", slot: SText}],
      root: {
        id: "col",
        k: NStack(DV, Within, [
          {id: "cnt", pos: "a0", k: NText("0"),
            style: {fg: Some(PRole(CrTextPrimary)), step: Some(Ts0)}},
          {id: "inc", pos: "aG", k: NButton("+1", AIncr("count")),
            style: {bg: Some(PRole(CrGrammarSoft)), motion: Some(MoFast), step: Some(Ts1)}}
        ]),
        style: {bg: Some(PRole(CrSurfaceDesk)), pad: Some(GroupPad), radius: Some(RaS)}
      }
    };
  }

  // Every node kind, every λ, every action, nested stacks — the emission and
  // parse branches in one app.
  public static function withList(): App {
    var items: Array<Val> = [
      recItem("a", "one"),
      recItem("b", "two"),
      recItem("c", "three")
    ];
    return {
      v: 0,
      cells: [{
        id: "todos",
        ty: TList(TRec([{name: "key", ty: TStr}, {name: "title", ty: TStr}])),
        init: VList(TRec([{name: "key", ty: TStr}, {name: "title", ty: TStr}]), items)
      }, {id: "seq", ty: TInt, init: VInt(4)}],
      edges: [],
      root: {
        id: "col",
        k: NStack(DV, Within, [
          {id: "add", pos: "a0", k: NButton("+", AAppend("todos", "seq", [{name: "title", from: XLit(VStr("four"))}]))},
          {id: "del", pos: "aG", k: NButton("-", ADrop("todos", XLit(VStr("a"))))},
          {id: "mv", pos: "az", k: NButton("mv", AMove("todos", "todos", "c", "a"))}
        ])
      }
    };
  }

  static function recItem(k: String, title: String): Val {
    var m = new Map<String, Val>();
    m.set("key", VStr(k));
    m.set("title", VStr(title));
    return VRec(m);
  }

  public static function kitchen(): App {
    return {
      v: 0,
      cells: [
        {id: "s", ty: TStr, init: VStr("hi")},
        {id: "n", ty: TInt, init: VInt(7)},
        {id: "b", ty: TBool, init: VBool(true)}
      ],
      edges: [
        {src: SCell("s"), fn: FIdStr, dst: "t1", slot: SText},
        {src: SCell("n"), fn: FShowInt, dst: "t2", slot: SText},
        {src: SCell("b"), fn: FShowBool, dst: "t3", slot: SText},
        {src: SCell("s"), fn: FUpper, dst: "put", slot: SLabel}
      ],
      root: {
        id: "col",
        k: NStack(DV, Sections, [
          {id: "t1", pos: "a0", k: NText("")},
          {id: "t2", pos: "aG", k: NText("")},
          {id: "t3", pos: "az", k: NText("")},
          {id: "put", pos: "aG0", k: NButton("", ASet("s", VStr("x")))},
          {id: "tog", pos: "aGG", k: NButton("T", AToggle({root: "b", steps: []}))},
          {id: "inc", pos: "aGz", k: NButton("+", AIncr("n"))},
          {id: "in", pos: "b0", k: NInput("s", "type")},
          {id: "row", pos: "bG", k: NStack(DH, Micro, [{id: "t4", pos: "a0", k: NText("deep")}])}
        ])
      }
    };
  }
}
