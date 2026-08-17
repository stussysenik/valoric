package ui;

import kernel.canonical.JsonValue;
import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import ui.File.Loaded;

#if js
import js.Browser;
#end

// Entry point. The document is the ledger's, never a fixture: what the last
// session left is what opens, and a ledger holding none opens the empty
// document. Every path runs through the kernel's own two gates — the workbench
// trusts nothing it did not parse — and no fetch sits inside the measured
// first-render window, since the bytes are already on the machine.
//
// Everything a window is not needed for stands above the `#if js` boundary, so
// the document source is provable under `--interp`.
class Main {
  // The ledger's slot on this machine. One key: the document at the head.
  public static inline var KEY = "vlr.doc";

  // A document has a name before it has anything else, and nothing carries one
  // yet — naming and switching documents is `studio`. One noun until then.
  public static inline var UNTITLED = "Untitled";

  // The document the ledger holds. Absent bytes open the empty document; bytes
  // the grammar refuses come back as the refusal, so a ledger that disagrees
  // with the kernel reaches the surface instead of drawing.
  public static function open(bytes: Null<String>): Parsed {
    return Parse.parseApp(bytes == null || bytes == "" ? Ser.serializeApp(empty()) : bytes);
  }

  // Nothing placed: one root frame, no cells, no edges. It is serialized and
  // read back by `open` rather than handed over as a value, so the document the
  // page starts from has been through the same gates as one off the ledger.
  public static function empty(): App {
    return ({v: 0, cells: [], edges: [],
             root: ({id: "root", k: NStack(DV, Within, [])} : Node)} : App);
  }

  // The bytes to store, read off the ledger's folded state — the same string
  // the ledger already holds, so storage is a rendering of it and not a second
  // copy of the document.
  public static function head(state: Null<JsonValue>): Null<String> {
    if (state == null || state.kind != JObject) return null;
    var a = state.oval.get("app");
    return (a != null && a.kind == JString) ? a.sval : null;
  }

  public static function name(): String {
    return UNTITLED;
  }

  #if js
  static function main() {
    var t0 = Browser.window.performance.now();

    // A gate can read this: an honest zero means the page threw nothing.
    var errs = 0;
    Browser.window.addEventListener("error", function(_) {
      errs++;
      Browser.document.getElementById("errs").textContent = Std.string(errs);
    });

    #if editharness
    // The falsifier's session runs instead of the page: it carries its own
    // document, so nothing here decides what is measured.
    HarnessEdit.run(t0);
    #else
    // A corpus document can be opened by name for a review; the ledger is the
    // default and the only thing a person's own work is ever read from.
    var src = pick("doc");
    var name = UNTITLED;
    var bytes = null;
    if (src != null) {
      bytes = haxe.Resource.getString(src);
      name = cap(src);
    } else {
      bytes = load();
    }

    // Recovery: an autosave from a previous session that did not close cleanly
    // offers a shadow copy. The user chooses — recover the draft, or discard it
    // and open the committed document as usual. The prompt is only offered when
    // an autosave exists; a clean session boots straight through.
    var recovered = tryRecover(t0);
    if (!recovered) {
      switch open(bytes) {
        case PApp(app):
          #if slowrender
          // Gate instrumentation: a build that deliberately blows the 100ms
          // law, so the gate can be shown to reject one instead of only ever
          // having accepted one.
          while (Browser.window.performance.now() - t0 < 150) {}
          #end
          keep();
          Shell.mount(app, name, t0);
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
    #end
  }

  // Check localStorage for an autosave shadow copy. If one exists, prompt the
  // user to recover it. Returns true if a recovery was performed (whether the
  // user accepted or the autosave parsed); false when there was no autosave.
  static function tryRecover(t0: Float): Bool {
    var bytes = try Browser.window.localStorage.getItem("vlr.autosave:untitled") catch (_) null;
    if (bytes == null) return false;
    var accept = try js.Syntax.code("confirm('A previously unsaved document was recovered. Open it?')") catch (_) false;
    if (!accept) {
      // Discard the shadow copy; the committed document opens as usual.
      try Browser.window.localStorage.removeItem("vlr.autosave:untitled") catch (_) {}
      try Browser.window.localStorage.removeItem("vlr.autosave:path") catch (_) {}
      return false;
    }
    switch File.load(bytes) {
      case LDoc(next, nextHist, meta):
        Shell.rt = next;
        Shell.hist = nextHist;
        Shell.name = meta.name;
        Shell.created = meta.created;
        Shell.dirty = true;
        FilePerform.boundPath = "";
        FilePerform.fromAutosave = true;
        var root = Browser.document.getElementById("wb");
        root.innerHTML = "";
        Shell.workspace = Browser.document.createDivElement();
        root.appendChild(Shell.workspace);
        root.appendChild(Shell.rail());
        Shell.buildPage();
        Shell.loop();
        return true;
      case LRefusal(r):
        // Corrupt autosave: surface the refusal, discard the shadow, open the
        // committed document as usual.
        try Browser.window.localStorage.removeItem("vlr.autosave:untitled") catch (_) {}
        try Browser.window.localStorage.removeItem("vlr.autosave:path") catch (_) {}
        var box = Browser.document.getElementById("wb");
        box.innerHTML = "";
        var p = Browser.document.createElement("p");
        p.className = "refuse";
        p.textContent = "The recovered document was refused — " + r.render();
        box.appendChild(p);
        return true;
    }
  }

  // The corpus documents this page may be pointed at by hand. A closed list:
  // a query string cannot name a resource that is not on it.
  static function pick(key: String): Null<String> {
    var q = Browser.window.location.search;
    if (q.length <= 1) return null;
    for (p in q.substr(1).split("&")) {
      var kv = p.split("=");
      if (kv.length == 2 && kv[0] == key && kv[1] == "clock") return kv[1];
    }
    return null;
  }

  static function cap(s: String): String {
    return s.charAt(0).toUpperCase() + s.substr(1);
  }

  // Storage is a machine the page does not own: a browser with it turned off
  // is a session that starts empty, not a page that throws.
  static function load(): Null<String> {
    try {
      return Browser.window.localStorage.getItem(KEY);
    } catch (e: Dynamic) return null;
  }

  // The ledger is written when the page goes away, which is the reload the
  // work has to survive. It reads the head the ledger folded rather than the
  // document on screen, so what is stored is what was committed.
  //
  // The read reaches into the shell because the shell holds the ledger and has
  // no seam that offers it. Reading is not a second source — the bytes are the
  // fold's own — but the write belongs beside `Doc.step`, and moves there the
  // moment that file is free to take one line.
  @:access(ui.Shell)
  static function keep(): Void {
    var write = function(_) {
      var h = Shell.hist;
      var b = h == null ? null : head(h.cur);
      if (b == null) return;
      try {
        Browser.window.localStorage.setItem(KEY, b);
      } catch (e: Dynamic) {}
    };
    Browser.window.addEventListener("pagehide", write);
    Browser.window.addEventListener("visibilitychange", function(e) {
      if (Browser.document.visibilityState == HIDDEN) write(e);
    });
  }
  #end
}
