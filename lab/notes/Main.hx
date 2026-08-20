import store.NotesStore;
import components.App;

#if js
import js.Browser;
#end

// Entry point — wired by index.html. Creates the store and mounts the app.
// Everything a window is not needed for stands above the `#if js` boundary,
// so the document source is provable under `--interp`.
class Main {
  public static inline var KEY = "valoric.notes.v1";

  #if js
  static function main() {
    var store = new NotesStore();
    var app = new App(store);
    var root = Browser.document.getElementById("app");
    app.mount(root);
  }
  #end
}
