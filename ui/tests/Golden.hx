package ui.tests;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.eval.Eval;
import ui.Backend;
import ui.Project;

// The dual-target payload: the projected golden document, serialized
// canonically. Prints without Sys or file IO so the same class runs under
// eval, JS (node) and C++, and the gate compares the three byte streams
// against the committed fixture. A canvas whose bytes drift between targets
// is a canvas that cannot be replayed, diffed, or trusted.
class Golden {
  static final VW = 960;
  static final VH = 600;

  static function say(s: String): Void {
    #if js
      js.Syntax.code("process.stdout.write({0})", s + "\n");
    #else
      Sys.print(s + "\n");
    #end
  }

  // The golden document arrives as bytes and goes through the kernel's own
  // two gates — the projection never sees an App that was not parsed.
  public static function doc(): App {
    return switch Parse.parseApp(haxe.Resource.getString("counter")) {
      case PApp(a): a;
      case PRefusal(r): throw 'the golden document refused: ${r.render()}';
    }
  }

  static function main() {
    var rt = Eval.init(doc());
    var m = Project.stub();
    say("--- frame: no selection ---");
    say(Frame.ser(Project.project(rt, null, VW, VH, m).frame));
    say("--- frame: button selected ---");
    say(Frame.ser(Project.project(rt, "inc", VW, VH, m).frame));
    say("--- hits ---");
    for (h in Project.project(rt, null, VW, VH, m).hits)
      say('${(h.id : String)} ${h.x} ${h.y} ${h.w} ${h.h}');

    // the app after three presses: the same document, a different frame
    var run = rt;
    for (i in 0...3) switch Eval.press(run, "inc") {
      case SOk(next): run = next;
      case SCheckout(_): run;
      case SRefusal(r): say("refused: " + r.render());
    }
    say("--- frame: after three presses ---");
    say(Frame.ser(Project.project(run, null, VW, VH, m).frame));
    say("--- vocabulary ---");
    for (n in Project.order(run.app)) {
      say(Say.kind(n) + " " + Say.val(run, n));
      for (r in Say.rows(run, n)) say("  " + r.name + " " + r.val);
    }

    // the same document read as logic: one scene, three targets, one byte
    // sequence — a graph that drifts between targets cannot be replayed either
    say("--- graph: logic ---");
    say(Frame.ser(Project.graph(rt, null, VW, VH, m).frame));
  }
}
