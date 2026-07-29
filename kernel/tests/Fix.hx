package tests;

import haxe.ds.Option;
import kernel.ir.Ir;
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
            {id: "title", pos: "a0", k: NText("Habits"),
              style: {fg: Some(PPaper(Pa0)), step: Some(Ts3)}},
            {id: "tally", pos: "aG", k: NText("Today"),
              style: {fg: Some(PBlue(Bl20)), step: Some(Ts1)}}
          ]), style: {bg: Some(PBlue(Bl70)), pad: Some(GroupPad), radius: Some(RaM)}},
          {id: "new", pos: "aG", k: NInput("draft", "Habit"),
            style: {bg: Some(PPaper(Pa0)), fg: Some(PInk(Ik100)), pad: Some(Within), radius: Some(RaS)}},
          {id: "add", pos: "aV", k: NButton("Add", AAppend("habits", "seq", [{name: "txt", from: OCell("draft")}])),
            style: {bg: Some(PGreen(Gr60)), fg: Some(PPaper(Pa0)), pad: Some(Within),
                    radius: Some(RaS), motion: Some(MoFast), step: Some(Ts1)}},
          {id: "list", pos: "az", k: NEach("habits", [
            {id: "row", pos: "a0", k: NStack(DH, Inline, [
              {id: "name", pos: "a0", k: NText(""),
                style: {fg: Some(PInk(Ik100)), step: Some(Ts0)}},
              {id: "mark", pos: "aG", k: NButton("", AToggle({root: "habits", steps: [PRow, PField("done")]})),
                style: {bg: Some(PAmber(Am20)), fg: Some(PAmber(Am70)), pad: Some(Inline), radius: Some(RaFull)}},
              {id: "del", pos: "az", k: NButton("Drop", ADrop("habits", OField("key"))),
                style: {fg: Some(PRed(Rd60)), pad: Some(Inline), step: Some(TsM1)}}
            ]), style: {bg: Some(PPaper(Pa0)), pad: Some(Within), radius: Some(RaS)}}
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
          {id: "add", pos: "a0", k: NButton("+", AAppend("todos", "seq", [{name: "title", from: OLit(VStr("four"))}]))},
          {id: "del", pos: "aG", k: NButton("-", ADrop("todos", OLit(VStr("a"))))},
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
