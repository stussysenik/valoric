package;

import kernel.golem.Provider;
import kernel.golem.Wire;
import kernel.golem.Golem;
import kernel.golem.Repair;
import kernel.ir.Parse;
import kernel.emit.Emit;
import kernel.emit.targets.Html;
import kernel.emit.skins.Inline;

// Generates a static landing page from a business description.
// Pipeline: prompt -> golem IR -> parse+repair -> emit Html -> file.
//
//   haxe -cp tasks --run Build "A comic shop called Planet Comics"
//
// Reads CEREBRAS_API_KEY / GROQ_API_KEY from .env.local or the environment.
class Build {
  // Minimal landing page IR — used when no key is set or generation fails.
  static var FALLBACK =
    '{"v":0,"cells":[],"edges":[],"root":{"id":"page","k":"stack","dir":"v","gap":"between-sections","kids":[{"id":"hero","k":"text","content":"Your Business Here","role":"head","pos":"a0","style":{"fg":"ink-100","step":"4"}},{"id":"tag","k":"text","content":"A short description of what you do and why it matters.","role":"body","pos":"aG","style":{"fg":"ink-70","step":"1"}},{"id":"feat","k":"stack","dir":"v","gap":"group-pad","kids":[{"id":"f1","k":"text","content":"Feature one","role":"sub","pos":"a0","style":{"fg":"ink-70","step":"2"}},{"id":"f2","k":"text","content":"Feature two","role":"sub","pos":"aG","style":{"fg":"ink-70","step":"2"}}],"pos":"b0","style":{"pad":"between-sections"}},{"id":"foot","k":"text","content":"Open Monday to Saturday","role":"note","pos":"c0","style":{"fg":"ink-50","step":"0"}}]}}';

  static function env(): Map<String, String> {
    var map = new Map<String, String>();
    try {
      var content = sys.io.File.getContent(".env.local");
      for (line in content.split("\n")) {
        line = StringTools.trim(line);
        if (line == "" || line.charAt(0) == "#") continue;
        var eq = line.indexOf("=");
        if (eq > 0) map.set(line.substr(0, eq), line.substr(eq + 1));
      }
    } catch (e:Dynamic) {}
    for (k in Sys.environment().keys()) map.set(k, Sys.environment().get(k));
    return map;
  }

  static function main() {
    var args = Sys.args();
    var prompt = args.length > 0 ? args[0] : "A small business with a hero, three features, and a footer";

    var doc = null;
    var env = env();
    var prov = Reg.pick(env);
    if (prov != null) {
      var key = env.get(Reg.env(prov.kind));
      var wire = Wires.live(key);
      Sys.stderr().writeString('golem: generating via ${Reg.name(prov.kind)}...\n');
      var bytes = Golem.create(prov, wire, prompt);
      if (bytes != "") {
        switch (Repair.parseWithRepair(bytes, prov, wire)) {
          case Ok(d):
            Sys.stderr().writeString("golem: generated + repaired\n");
            doc = d;
          case Fail(why):
            Sys.stderr().writeString('golem: repair failed at ${why.path}: ${why.msg}\n');
        }
      } else {
        Sys.stderr().writeString("golem: no bytes returned\n");
      }
    } else {
      Sys.stderr().writeString("build: no key (set CEREBRAS_API_KEY), using fallback\n");
    }

    if (doc == null) doc = FALLBACK;

    switch (Parse.parseApp(doc)) {
      case PApp(app):
        var html = Emit.app(app, new Html(false), new Inline());
        var out = "bin/build.html";
        sys.io.File.saveContent(out, html);
        Sys.println('wrote $out (${html.length} bytes)');
      case PRefusal(why):
        Sys.stderr().writeString('parse failed: ${why.gate} at ${why.path}: ${why.msg}\n');
        Sys.exit(1);
    }
  }
}
