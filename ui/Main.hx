package ui;

import js.Browser;
import kernel.ir.Ir;
import kernel.ir.Parse;

// Entry point. The golden document ships inside the bundle as compile-time
// resource bytes and still runs through the kernel's own two gates — the
// workbench trusts nothing it did not parse. No fetch sits inside the
// measured first-render window: load start is the resource read.
class Main {
  static function main() {
    var t0 = Browser.window.performance.now();

    // A gate can read this: an honest zero means the page threw nothing.
    var errs = 0;
    Browser.window.addEventListener("error", function(_) {
      errs++;
      Browser.document.getElementById("errs").textContent = Std.string(errs);
    });

    var params = new Map<String, String>();
    var q = Browser.window.location.search;
    if (q.length > 1) for (p in q.substr(1).split("&")) {
      var kv = p.split("=");
      if (kv.length == 2) params.set(kv[0], kv[1]);
    }
    var src = params.exists("doc") && params.get("doc") == "clock" ? "clock" : "counter";
    switch Parse.parseApp(haxe.Resource.getString(src)) {
      case PApp(app):
        #if slowrender
        // Gate instrumentation: a build that deliberately blows the 100ms
        // law, so the gate can be shown to reject one instead of only ever
        // having accepted one.
        while (Browser.window.performance.now() - t0 < 150) {}
        #end
        Shell.mount(app, title(src), t0);
      case PRefusal(r):
        // refusal surface: inline, plain language, never the word "error"
        var box = Browser.document.getElementById("wb");
        box.innerHTML = "";
        var p = Browser.document.createElement("p");
        p.className = "refuse";
        p.textContent = "This document was refused before it could be drawn — " + r.render();
        box.appendChild(p);
    }
  }

  // An app has a name before it has anything else. Until documents carry one,
  // the resource it came from is its name — derived, never invented.
  static function title(path: String): String {
    var file = path.split("/").pop();
    var stem = file.split(".")[0];
    return stem.charAt(0).toUpperCase() + stem.substr(1);
  }
}
