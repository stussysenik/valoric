package golem;

import golem.Golem;

// One prompt to one document, on stdout or to a path. The interactive end of the
// same core the scorecard measures — no second loop, no second bound.
//
//   haxe -cp . --main golem.Gen --interp -- "a todo list" [out.json]
class Gen {
  static function main() {
    var args = Sys.args();
    if (args.length == 0) {
      Sys.println("usage: golem.Gen <prompt> [out.json]");
      Sys.exit(2);
    }
    var k = Golem.key();
    if (k == "") {
      Sys.println("CEREBRAS_API_KEY is not set");
      Sys.exit(2);
    }
    var shot = Golem.shots(["kernel/corpus/todos.json", "kernel/corpus/tracker.json"]);
    var t0 = haxe.Timer.stamp();
    var made = Golem.make(Golem.CEREBRAS, k, args[0], shot, s -> Sys.println('· $s'));
    var took = Std.int((haxe.Timer.stamp() - t0) * 1000);

    switch made {
      case MApp(bytes, tries):
        Sys.println('accepted after $tries repair(s) in ${took}ms, ${bytes.length} bytes');
        if (args.length > 1) {
          sys.io.File.saveContent(args[1], bytes);
          Sys.println('wrote ${args[1]}');
        } else Sys.println(bytes);
      case MTrail(trail):
        Sys.println('refused after ${trail.length} attempt(s) in ${took}ms:');
        for (r in trail) Sys.println('  ${r.render()}');
        Sys.exit(1);
      case MFail(why):
        Sys.println('failed in ${took}ms: $why');
        Sys.exit(1);
    }
  }
}
