import store.BuilderStore;
import components.App;

#if js
import js.Browser;
#end

class Main {
  #if js
  static function main() {
    var builder = new BuilderStore();
    var app = new App(builder);
    var root = Browser.document.getElementById("app");
    app.mount(root);
  }
  #end
}
