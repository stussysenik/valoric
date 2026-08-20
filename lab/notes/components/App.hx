package components;

import component.Component;
import store.NotesStore;

// App — the root component. Lays out sidebar, editor, preview in a 3-column row.
class App extends Component {
  var store:NotesStore;
  var sidebar:Sidebar;
  var editor:Editor;
  var preview:Preview;

  public function new(store:NotesStore) {
    super("div", "h-100 flex");
    this.store = store;
  }

  public override function mount(parent:js.html.Element):Component {
    parent.appendChild(getElement());
    refresh();

    // Subscribe to store changes — re-render on every state change.
    store.subscribe((_) -> refresh());
    return this;
  }

  public override function render():String {
    return '<div class="flex flex-column h-100 w-100">'
      + '<div class="flex flex-row flex-auto">'
      + '<div id="col-sidebar"></div>'
      + '<div class="flex flex-column flex-auto">'
      + '<div id="col-editor"></div>'
      + '<div id="col-preview"></div>'
      + '</div>'
      + '</div>'
      + '</div>';
  }

  public override function bind():Void {
    #if js
    var root = getElement();
    var sidebarEl = root.querySelector("#col-sidebar");
    var editorEl = root.querySelector("#col-editor");
    var previewEl = root.querySelector("#col-preview");

    if (sidebar == null) {
      sidebar = new Sidebar(store);
      editor = new Editor(store);
      preview = new Preview(store);
    }
    sidebar.mount(cast(sidebarEl, js.html.Element));
    editor.mount(cast(editorEl, js.html.Element));
    preview.mount(cast(previewEl, js.html.Element));
    #end
  }
}
