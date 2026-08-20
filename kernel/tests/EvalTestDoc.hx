package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.eval.Eval;

// Builds known-good test IR (reusing Fix fixtures), serializes each to
// canonical JSON, then runs the Haxe evaluator and prints expected results.
// The browser harness loads the JSON and asserts the JS evaluator matches
// these interp-computed expectations.
class EvalTestDoc {
  // Custom nav doc: router cell + two screens + set-to-literal buttons.
  static function nav(): App {
    return {
      v: 0,
      cells: [{id:"route", ty:TStr, init:VStr("home")}],
      edges: [{src:SCell("route"), fn:FIdStr, dst:"route-val", slot:SText}],
      root: {id:"app", k:NStack(DV, Within, [
        {id:"route-val", pos:"a0", k:NText("")},
        {id:"go-about", pos:"a0", k:NButton("go about", ASet("route", VStr("about")))},
        {id:"go-home", pos:"a0", k:NButton("go home", ASet("route", VStr("home")))},
        {id:"screen", pos:"a0", k:NScreen("route", [
          {id:"home", pos:"a0", k:NText("Home screen — the default route")},
          {id:"about", pos:"a0", k:NText("About screen — describes the product")}
        ])}
      ])}
    };
  }

  // Counter with a derived dbl cell (count * 2).
  static function counterDbl(): App {
    return {
      v: 0,
      cells: [
        {id:"count", ty:TInt, init:VInt(0)},
        {id:"dbl", ty:TInt, from:XBin(BMul, XCell("count"), XLit(VInt(2)))}
      ],
      edges: [
        {src:SCell("count"), fn:FShowInt, dst:"cnt", slot:SText},
        {src:SCell("dbl"), fn:FShowInt, dst:"dbl-val", slot:SText}
      ],
      root: {id:"app", k:NStack(DV, Within, [
        {id:"cnt", pos:"a0", k:NText("0")},
        {id:"inc", pos:"a0", k:NButton("+1", AIncr("count"))},
        {id:"dbl-val", pos:"a0", k:NText("")}
      ])}
    };
  }

  static function valStr(v:Val): String {
    return switch v {
      case VStr(s): '"$s"';
      case VInt(n): '$n';
      case VBool(b): '$b';
      case VList(_): '<list>';
      case VRec(_): '<rec>';
    }
  }

  static function main() {
    var docs:Array<{name:String, app:App}> = [
      {name:"tip", app:Fix.tip()},
      {name:"counter", app:Fix.counter()},
      {name:"counterDbl", app:counterDbl()},
      {name:"nav", app:nav()},
    ];
    for (d in docs) {
      Sys.println('===DOC=== ${d.name}');
      Sys.println(Ser.serializeApp(d.app));
      var rt = Eval.init(d.app);
      Sys.println('===INIT=== ${d.name}');
      for (c in d.app.cells) {
        var v = Eval.cellVal(rt, c.id);
        Sys.println('${c.id} = ${v == null ? "null" : valStr(v)}');
      }
      Sys.println('===SLOTS=== ${d.name}');
      for (e in d.app.edges) {
        var s = Eval.slotVal(rt, e.dst, e.slot);
        Sys.println('${e.dst}\\t${switch e.slot{case SText:"text";case SLabel:"label";}} = $s');
      }
      Sys.println('===PULSE=== ${d.name}');
      switch (d.name) {
        case "tip":
          var s = Eval.pulse(rt, [{cell:"bill", val:VStr("100")}]);
          switch s { case SOk(n):
            Sys.println('tip=' + valStr(Eval.cellVal(n,"tip")));
            Sys.println('label=' + valStr(Eval.cellVal(n,"label")));
            Sys.println('slot:tip-val=' + Eval.slotVal(n,"tip-val",SText));
            Sys.println('slot:tip-label=' + Eval.slotVal(n,"tip-label",SText));
            case _: Sys.println("REFUSED");
          }
        case "counter":
          var s = Eval.pulse(rt, [{cell:"count", val:VInt(5)}]);
          switch s { case SOk(n):
            Sys.println('count=' + valStr(Eval.cellVal(n,"count")));
            Sys.println('slot:cnt=' + Eval.slotVal(n,"cnt",SText));
            case _: Sys.println("REFUSED");
          }
        case "counterDbl":
          var s = Eval.pulse(rt, [{cell:"count", val:VInt(3)}]);
          switch s { case SOk(n):
            Sys.println('count=' + valStr(Eval.cellVal(n,"count")));
            Sys.println('dbl=' + valStr(Eval.cellVal(n,"dbl")));
            Sys.println('slot:cnt=' + Eval.slotVal(n,"cnt",SText));
            Sys.println('slot:dbl-val=' + Eval.slotVal(n,"dbl-val",SText));
            case _: Sys.println("REFUSED");
          }
        case "nav":
          var s = Eval.pulse(rt, [{cell:"route", val:VStr("about")}]);
          switch s { case SOk(n):
            Sys.println('route=' + valStr(Eval.cellVal(n,"route")));
            Sys.println('slot:route-val=' + Eval.slotVal(n,"route-val",SText));
            case _: Sys.println("REFUSED");
          }
        case _:
      }
      Sys.println('===END===');
    }
  }
}
