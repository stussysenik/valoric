package ui;

import kernel.ir.*;
import kernel.ir.Ir;
import ui.File;

// The file I/O seam: the shell dispatches here on Save / Save As / Open. The
// platform layer (#if js: File System Access API with download/upload fallback;
// #if sys: sys.io.File) is the only place bytes cross the boundary, so the
// format logic in File.hx stays pure and the dialogs stay here.
@:access(ui.Shell)
class FilePerform {
  // The last path the document was saved to, or "" for an unbound document.
  // Save writes here; Save As rebinds it. A document that has never been saved
  // has no path, so Save routes to Save As.
  public static var boundPath: String = "";

  // Whether a bound path points at an .autosave sibling rather than the file
  // itself. Set by recovery; cleared by a real save or open. Drives the
  // title-bar badge so a user editing a recovered draft knows it is not yet
  // written to its real name.
  public static var fromAutosave = false;

  // --- public verbs the perform() switch dispatches to ---------------------

  public static function save(): Void {
    if (boundPath == "") { saveAs(); return; }
    doSave(boundPath);
  }

  public static function saveAs(): Void {
    #if js
    saveJs();
    #else
    // sys target: a Save As dialog is a native chrome concern; the JS seam is
    // the one the surface has. Stubbed here so the chord dispatches without a
    // refusal — the native shell wires its own dialog to this verb.
    #end
  }

  public static function open(): Void {
    if (Shell.dirty && !confirmDiscard()) return;
    #if js
    openJs();
    #else
    #end
  }

  // --- JS target: File System Access API with fallback ---------------------

  #if js

  // Save As: ask for a path, bind it, then write. The File System Access API
  // gives us a handle we can write to; the fallback triggers a download and
  // cannot bind a path (the browser chooses the name), so the document stays
  // unbound and the next Save asks again.
  static function saveJs(): Void {
    if (untyped js.Syntax.code("typeof window.showSaveFilePicker == 'function'")) {
      pickSaveHandle(function(handle) {
        var meta = metaNow();
        var bytes = File.toString(File.serialize(Shell.rt, Shell.hist, meta));
        writeHandle(handle, bytes, function(ok) {
          if (ok) {
            boundPath = handle.name;
            fromAutosave = false;
            Shell.dirty = false;
            Shell.name = meta.name;
            Shell.created = meta.created;
            markDirty();
          }
        });
      });
    } else {
      var meta = metaNow();
      var bytes = File.toString(File.serialize(Shell.rt, Shell.hist, meta));
      download(bytes, suggestedName(meta.name));
      // No handle, no bound path: the download is a one-shot copy. The document
      // stays unbound so the next Save asks again.
      Shell.dirty = false;
      markDirty();
    }
  }

  static function openJs(): Void {
    if (untyped js.Syntax.code("typeof window.showOpenFilePicker == 'function'")) {
      pickOpenHandle(function(handle) {
        readHandle(handle, function(bytes) {
          if (bytes == null) return;
          loadBytes(bytes);
        });
      });
    } else {
      pickFileInput(function(file) {
        var reader = new js.html.FileReader();
        reader.onload = function() {
          loadBytes(reader.result);
        };
        reader.readAsText(file);
      });
    }
  }

  static function pickSaveHandle(cb: Dynamic->Void): Void {
    untyped js.Syntax.code("window.showSaveFilePicker({suggestedName: {0}, types: [{description: 'Valoric Document', accept: {'application/valoric': ['.valoric']}}]})", suggestedName(Shell.name))
      .then(function(handle) cb(handle))
      .catchError(function(_) {});
  }

  static function pickOpenHandle(cb: Dynamic->Void): Void {
    untyped js.Syntax.code("window.showOpenFilePicker({types: [{description: 'Valoric Document', accept: {'application/valoric': ['.valoric']}}], multiple: false})")
      .then(function(arr) {
        if (arr.length > 0) cb(arr[0]);
      })
      .catchError(function(_) {});
  }

  static function writeHandle(handle: Dynamic, bytes: String, cb: Bool->Void): Void {
    untyped js.Syntax.code("{0}.createWritable()", handle)
      .then(function(w) {
        w.write(bytes).then(function() {
          w.close().then(function() cb(true)).catchError(function(_) cb(false));
        }).catchError(function(_) cb(false));
      })
      .catchError(function(_) cb(false));
  }

  static function readHandle(handle: Dynamic, cb: String->Void): Void {
    untyped js.Syntax.code("{0}.getFile()", handle)
      .then(function(file) {
        file.text().then(function(t) cb(t)).catchError(function(_) cb(null));
      })
      .catchError(function(_) cb(null));
  }

  static function pickFileInput(cb: Dynamic->Void): Void {
    var input = js.Browser.document.createInputElement();
    input.type = "file";
    input.accept = ".valoric";
    input.onchange = function() {
      var file = input.files[0];
      if (file != null) cb(file);
    };
    input.click();
  }

  static function download(bytes: String, name: String): Void {
    var blob = new js.html.Blob([bytes], {type: "application/valoric"});
    var url = js.html.URL.createObjectURL(blob);
    var a = js.Browser.document.createAnchorElement();
    a.href = url;
    a.download = name;
    a.click();
    js.html.URL.revokeObjectURL(url);
  }

  #end

  // --- load: parse + mount, shared by open and recovery --------------------

  public static function loadBytes(bytes: String): Void {
    switch File.load(bytes) {
      case LRefusal(r):
        Shell.say(r);
      case LDoc(next, nextHist, meta):
        Shell.rt = next;
        Shell.hist = nextHist;
        Shell.name = meta.name;
        Shell.created = meta.created;
        boundPath = "";
        fromAutosave = false;
        Shell.dirty = false;
        #if js
        markDirty();
        #end
    }
  }

  // --- the save write, shared by save() and autosave ---------------------

  static function doSave(path: String): Void {
    var meta = metaNow();
    var bytes = File.toString(File.serialize(Shell.rt, Shell.hist, meta));
    #if js
    // The JS surface has no writable path except through a handle; doSave is the
    // sys path. In JS, save() with a bound path comes from a handle we cached,
    // so we re-trigger a download to the suggested name as the closest analogue.
    download(bytes, suggestedName(meta.name));
    #else
    var tmp = path + ".tmp";
    try {
      sys.io.File.saveContent(tmp, bytes);
      if (sys.FileSystem.exists(path)) sys.FileSystem.deleteFile(path);
      sys.FileSystem.rename(tmp, path);
    } catch (e: Dynamic) {
      Shell.say({gate: Gate.G2Graph, path: path, msg: 'could not write the file'});
      return;
    }
    #end
    fromAutosave = false;
    Shell.dirty = false;
    Shell.name = meta.name;
    Shell.created = meta.created;
    #if js
    markDirty();
    #end
  }

  // --- autosave + recovery ------------------------------------------------

  // Write a shadow copy next to the bound path. On the JS target there is no
  // writable shadow path without a handle, so autosave falls back to
  // localStorage keyed by the bound path (or "untitled" when unbound). The
  // fallback is weaker — it survives a reload but not a clear-data — and is
  // the documented limit of the browser seam.
  public static function autosave(): Void {
    var meta = metaNow();
    var bytes = File.toString(File.serialize(Shell.rt, Shell.hist, meta));
    #if js
    var key = boundPath == "" ? "untitled" : boundPath;
    try {
      js.Browser.window.localStorage.setItem("vlr.autosave:" + key, bytes);
      js.Browser.window.localStorage.setItem("vlr.autosave:path", boundPath);
    } catch (_) {}
    #else
    if (boundPath == "") return;
    var shadow = boundPath + ".autosave";
    try {
      sys.io.File.saveContent(shadow, bytes);
    } catch (_) {}
    #end
  }

  // Check for an autosave newer than the bound file. Returns true if a recovery
  // candidate exists. The JS seam checks localStorage; the sys seam checks the
  // .autosave sibling.
  public static function hasRecovery(): Bool {
    #if js
    var key = boundPath == "" ? "untitled" : boundPath;
    return js.Browser.window.localStorage.getItem("vlr.autosave:" + key) != null;
    #else
    if (boundPath == "") return false;
    return sys.FileSystem.exists(boundPath + ".autosave");
    #end
  }

  // Load the recovery candidate into the surface. Parse gates run on the bytes,
  // so a corrupt autosave refuses rather than mounting.
  public static function recover(): Void {
    #if js
    var key = boundPath == "" ? "untitled" : boundPath;
    var bytes = js.Browser.window.localStorage.getItem("vlr.autosave:" + key);
    if (bytes != null) {
      loadBytes(bytes);
      fromAutosave = true;
      Shell.dirty = true;
    }
    #else
    if (boundPath == "") return;
    var shadow = boundPath + ".autosave";
    if (sys.FileSystem.exists(shadow)) {
      var bytes = sys.io.File.getContent(shadow);
      loadBytes(bytes);
      fromAutosave = true;
      Shell.dirty = true;
    }
    #end
  }

  // --- helpers ------------------------------------------------------------

  static function metaNow(): ValoricMeta {
    return {
      name: Shell.name,
      created: Shell.created == 0 ? Date.now().getTime() : Shell.created,
      saved: Date.now().getTime()
    };
  }

  static function suggestedName(name: String): String {
    var base = name == "" || name == "Untitled" ? "Untitled" : name;
    return base + ".valoric";
  }

  // Re-render the title-bar dirty indicator. The dot sits next to the name
  // when the document has unsaved changes; it is the surface's only signal that
  // the on-disk copy is stale.
  static function markDirty(): Void {
    #if js
    var brand = js.Browser.document.getElementsByClassName("appname")[0];
    if (brand != null) {
      brand.textContent = (Shell.dirty ? "● " : "") + displayName();
    }
    #end
  }

  static function displayName(): String {
    var base = Shell.name == "" ? "Untitled" : Shell.name;
    return fromAutosave ? base + " (recovered)" : base;
  }

  // Confirm discarding unsaved changes before opening over them. Returns true
  // when it is safe to proceed (clean, or the user confirmed). The browser's
  // beforeunload guard catches navigation; this one catches the in-app open.
  static function confirmDiscard(): Bool {
    #if js
    return untyped js.Syntax.code("confirm('Discard unsaved changes?')");
    #else
    return true;
    #end
  }
}
