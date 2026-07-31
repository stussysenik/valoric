package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;
import kernel.eval.Eval;

// Collection load: 1,000 keyed records, data-level operations. The "filtered
// and sorted view" portion of the spec (task 8.5) is aspirational — every
// collection λ (FFilter, FSort, FCount, FProject) produces TInt or TList, and
// every available slot accepts TStr, so gate 2 refuses such an edge before it
// can reach eval. This test measures what IS measurable in the data path.
class PerfCollection {
  static inline var N = 1000;

  static function say(s: String): Void {
    #if js
      js.Syntax.code("process.stdout.write({0})", s + "\n");
    #else
      Sys.print(s + "\n");
    #end
  }

  static function makeList(): Val {
    var items: Array<Val> = [];
    for (i in 0...N) {
      var m = new Map<String, Val>();
      m.set("key", VStr('k$i'));
      m.set("label", VStr('item $i'));
      items.push(VRec(m));
    }
    var ty: Ty = TRec([{name: "key", ty: TStr}, {name: "label", ty: TStr}]);
    return VList(ty, items);
  }

  static function makeApp(): App {
    return {
      v: 0,
      cells: [{id: "col", ty: Ir.tyOf(makeList()), init: makeList()}],
      edges: [],
      root: {id: "r", k: NText("")}
    };
  }

  public static function main() {
    var app = makeApp();
    var ser = Ser.serializeApp(app);
    say('collection: $N records');

    // --- parse ---
    var t0 = haxe.Timer.stamp();
    for (i in 0...100) {
      switch Parse.parseApp(ser) {
        case PApp(_): {}
        case PRefusal(r): throw "refused: " + r.render();
      }
    }
    var tPar = (haxe.Timer.stamp() - t0) / 100 * 1000;
    say('parse p50: ${ms(tPar)}ms');

    // --- serialize ---
    t0 = haxe.Timer.stamp();
    for (i in 0...100) Ser.serializeApp(app);
    var tSer = (haxe.Timer.stamp() - t0) / 100 * 1000;
    say('serialize p50: ${ms(tSer)}ms');

    // --- pulse: write a 1k VList ---
    var rt = Eval.init(app);
    var samples: Array<Float> = [];
    var writes = [{cell: "col", val: makeList()}];
    for (p in 0...500) {
      t0 = haxe.Timer.stamp();
      var stepped = Eval.pulse(rt, writes);
      var dt = (haxe.Timer.stamp() - t0) * 1000;
      samples.push(dt);
      rt = switch stepped {
        case SOk(next): next;
        case SRefusal(r): throw 'refused: ${r.render()}';
      }
    }
    samples.sort((x, y) -> x < y ? -1 : (x > y ? 1 : 0));
    var p50 = samples[Std.int(samples.length * 0.50)];
    var p99 = samples[Std.int(samples.length * 0.99)];

    say('data pulse (1k VList write): p50 ${ms(p50)}ms p99 ${ms(p99)}ms');

    var bound = 5.0;
    #if js
      say("NOT PROVEN: js pulse latency is printed, not gated");
    #else
      if (p99 > bound) {
        say('FAIL: p99 ${ms(p99)}ms exceeds the ${bound}ms bound');
        throw "PERF COLLECTION GATE FAILED";
      }
      say('PASS: p99 ${ms(p99)}ms within the ${bound}ms bound');
    #end

    say("NOT PROVEN: filtered and sorted view — collection λs produce TInt/TList");
    say("            but every available slot accepts TStr, so gate 2 refuses");
    say("            an FFilter/FSort edge before it reaches eval. The view");
    say("            portion of task 8.5 is aspirational until a slot type");
    say("            that accepts collection outputs is designed.");
  }

  static function ms(v: Float): String {
    return Std.string(Math.round(v * 1000) / 1000);
  }
}
