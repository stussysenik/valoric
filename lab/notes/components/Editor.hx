package components;

import component.Component;
import store.NotesStore;
import StringTools;

// Editor — title input + markdown body textarea for the selected note.
class Editor extends Component {
  var store:NotesStore;

  public function new(store:NotesStore) {
    super("div", "flex-auto flex flex-column pa3 overflow-y-auto");
    this.store = store;
  }

  public override function render():String {
    var note = store.selected();
    if (note == null) {
      return '<div class="flex items-center justify-center h-100 gray i f4">'
        + 'Select a note or create a new one.</div>';
    }
    var out = '';
    out += '<input id="input-title" class="input-title f3 fw6 bn outline-0 mb2" ';
    out += 'placeholder="Title" value="${escapeAttr(note.title)}">';
    out += '<textarea id="input-body" class="input-body flex-auto bn outline-0 resize-none f5 lh-copy" ';
    out += 'placeholder="Write in markdown...">${escapeBody(note.body)}</textarea>';
    return out;
  }

  public override function bind():Void {
    #if js
    var titleEl = getElement().querySelector("#input-title");
    var bodyEl = getElement().querySelector("#input-body");
    if (titleEl != null && bodyEl != null) {
      var title = cast(titleEl, js.html.InputElement);
      var body = cast(bodyEl, js.html.TextAreaElement);
      var note = store.selected();
      if (note != null) {
        title.addEventListener("input", (_) ->
          store.updateNote(note.id, title.value, body.value));
        body.addEventListener("input", (_) ->
          store.updateNote(note.id, title.value, body.value));
      }
    }
    #end
  }

  function escapeAttr(s:String):String return StringTools.replace(s, "\"", "&quot;");
  function escapeBody(s:String):String {
    s = StringTools.replace(s, "&", "&amp;");
    s = StringTools.replace(s, "<", "&lt;");
    return s;
  }
}
