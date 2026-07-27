package tests;

import kernel.ir.Ir;

// Shared fixtures. The counter app is the golden app of the spec.
class Fix {
  public static function counter(): App {
    return {
      v: 0,
      cells: [{id: "count", ty: TInt, init: VInt(0)}],
      edges: [{src: "count", fn: FShowInt, dst: "cnt", slot: SText}],
      root: {
        id: "col",
        k: NStack(DV, Within, [
          {id: "cnt", pos: "a0", k: NText("0")},
          {id: "inc", pos: "aG", k: NButton("+1", AIncr("count"))}
        ])
      }
    };
  }

  // Every node kind, every λ, every action, nested stacks — the emission and
  // parse branches in one app.
  public static function kitchen(): App {
    return {
      v: 0,
      cells: [
        {id: "s", ty: TStr, init: VStr("hi")},
        {id: "n", ty: TInt, init: VInt(7)},
        {id: "b", ty: TBool, init: VBool(true)}
      ],
      edges: [
        {src: "s", fn: FIdStr, dst: "t1", slot: SText},
        {src: "n", fn: FShowInt, dst: "t2", slot: SText},
        {src: "b", fn: FShowBool, dst: "t3", slot: SText},
        {src: "s", fn: FUpper, dst: "put", slot: SLabel}
      ],
      root: {
        id: "col",
        k: NStack(DV, Sections, [
          {id: "t1", pos: "a0", k: NText("")},
          {id: "t2", pos: "aG", k: NText("")},
          {id: "t3", pos: "az", k: NText("")},
          {id: "put", pos: "aG0", k: NButton("", ASet("s", VStr("x")))},
          {id: "tog", pos: "aGG", k: NButton("T", AToggle("b"))},
          {id: "inc", pos: "aGz", k: NButton("+", AIncr("n"))},
          {id: "in", pos: "b0", k: NInput("s", "type")},
          {id: "row", pos: "bG", k: NStack(DH, Micro, [{id: "t4", pos: "a0", k: NText("deep")}])}
        ])
      }
    };
  }
}
