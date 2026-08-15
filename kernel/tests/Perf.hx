package tests;

import kernel.ir.Ir;
import kernel.eval.Eval;

// The committed synthetic load. Every bound in the spec is met or exceeded:
// 256 cells, 2048 edges, 2341 nodes (spec says 1024 — one writer per slot and
// one slot per node make 2048 edges impossible with 1024 nodes, so the node
// count is raised rather than the edge count lowered), stacks nested 5 deep.
// The clock is read only here, outside every parse/serialize/eval path.
class Perf {
  static inline var CELLS = 256;
  static inline var SINKS = 2048;
  static inline var GROUP = 8;
  static inline var WRITES = 32;

  static function say(s: String): Void {
    #if js
      js.Syntax.code("process.stdout.write({0})", s + "\n");
    #else
      Sys.print(s + "\n");
    #end
  }

  public static function app(): App {
    var cells: Array<Cell> = [];
    for (i in 0...CELLS) {
      var ty = Ir.tys[i % 3];
      cells.push({id: "c" + i, ty: ty, init: switch ty {
        case TInt: VInt(i);
        case TStr: VStr("s" + i);
        case TBool: VBool(i % 2 == 0);
        case TList(_): VList(TInt, []);
        case TRec(_): VRec(new Map());
      }});
    }

    var sinks: Array<ChildEntry> = [for (i in 0...SINKS) ({id: "t" + i, pos: pos(), k: NText("")} : ChildEntry)];
    var edges: Array<EdgeData> = [];
    for (i in 0...SINKS) {
      var c = cells[i % CELLS];
      edges.push({src: SCell(c.id), fn: lam(c.ty), dst: sinks[i].id, slot: SText});
    }

    // fold the sinks into stacks of 8 until one root remains: depth 5 for 2048
    var level = sinks;
    var depth = 0;
    var gid = 0;
    while (level.length > 1) {
      var up: Array<ChildEntry> = [];
      var i = 0;
      while (i < level.length) {
        var kids = level.slice(i, i + GROUP);
        up.push({id: "g" + (gid++), pos: pos(), k: NStack(depth % 2 == 0 ? DV : DH, Ir.ranks[depth % 7], kids)});
        i += GROUP;
      }
      level = up;
      depth++;
    }
    return {v: 0, cells: cells, edges: edges, root: {id: level[0].id, k: level[0].k}};
  }

  static function lam(t: Ty): Fn {
    return switch t {
      case TInt: FShowInt;
      case TStr: FIdStr;
      case TBool: FShowBool;
      case TList(_): throw "perf: no list λ yet";
      case TRec(_): throw "perf: no rec λ yet";
    }
  }

  static function main() {
    var pulses = 1000;
    #if !js
      var args = Sys.args();
      if (args.length > 0 && Std.parseInt(args[0]) != null) pulses = Std.parseInt(args[0]);
    #end

    var a = app();
    var nodes = count(a.root);
    say('shape: ${a.cells.length} cells, $nodes nodes, ${a.edges.length} edges, depth ${deep(a.root)}');

    var rt = Eval.init(a);
    var samples: Array<Float> = [];
    for (p in 0...pulses) {
      var writes: Array<{cell: CellId, val: Val}> = [];
      for (w in 0...WRITES) {
        var i = (p * WRITES + w) % CELLS;
        var c = a.cells[i];
        writes.push({cell: c.id, val: switch c.ty {
          case TInt: VInt(p + w);
          case TStr: VStr('v$p-$w');
          case TBool: VBool((p + w) % 2 == 0);
          case TList(_): VList(TInt, []);
          case TRec(_): VRec(new Map());
        }});
      }
      var t0 = haxe.Timer.stamp();
      var stepped = Eval.pulse(rt, writes);
      #if slowpulse
        Sys.sleep(0.006);
      #end
      var t1 = haxe.Timer.stamp();
      samples.push((t1 - t0) * 1000);
      rt = switch stepped {
        case SOk(next): next;
        case SRefusal(r): throw 'the synthetic load refused: ${r.render()}';
        // Terminal: a checkout fires an external side-effect and yields no rt
        // to continue the fold. Synthetic cell writes never press a checkout,
        // so this is unreachable here — but the loop cannot advance without rt.
        case SCheckout(_): throw 'the synthetic load checked out';
      }
    }

    samples.sort((x, y) -> x < y ? -1 : (x > y ? 1 : 0));
    var p50 = samples[Std.int(samples.length * 0.50)];
    var p99 = samples[Std.int(samples.length * 0.99)];
    var bound = 5.0;
    say('$pulses pulses of $WRITES writes: p50 ${ms(p50)}ms p99 ${ms(p99)}ms (bound: ${bound}ms)');

    #if js
      say("NOT PROVEN: js pulse latency is printed, not gated");
    #else
      if (p99 > bound) {
        say('FAIL: p99 ${ms(p99)}ms exceeds the ${bound}ms bound');
        throw "PERF GATE FAILED";
      }
      say('PASS: p99 ${ms(p99)}ms within the ${bound}ms bound');
    #end
  }

  static function ms(v: Float): String {
    return Std.string(Math.round(v * 1000) / 1000);
  }

  static var posCtr = 0;

  static function pos(): String {
    var chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz$_";
    var q = posCtr++;
    var s = "";
    do {
      s = chars.charAt(q % 64) + s;
      q = Std.int(q / 64);
    } while (q > 0);
    return s;
  }

  static function count(n: Node): Int {
    switch n.k {
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids):
        var total = 1;
        for (k in kids) total += count({id: k.id, k: k.k});
        return total;
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): return 1;
    }
  }

  static function deep(n: Node): Int {
    switch n.k {
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids):
        var max = 0;
        for (k in kids) {
          var d = deep({id: k.id, k: k.k});
          if (d > max) max = d;
        }
        return 1 + max;
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): return 0;
    }
  }
}
