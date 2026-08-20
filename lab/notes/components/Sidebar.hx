package components;

import component.Component;
import store.NotesStore;
import store.Note;
import md.Markdown;
import StringTools;

#if js
import js.Browser;
import js.html.Element;
#end

// Sidebar — note list with search, new-note button.
class Sidebar extends Component {
  var store:NotesStore;

  public function new(store:NotesStore) {
    super("div", "w-30 h-100 bg-light-gray flex flex-column");
    this.store = store;
  }

  public override function render():String {
    var s = store.state();
    var q = s.query.toLowerCase();
    var items = filterNotes(s.notes, q);

    var out = "";
    out += '<div class="flex items-center justify-between pa2 bb b--light-silver">';
    out += '<span class="f6 fw6 gray ttc">Notes</span>';
    out += '<button id="btn-new" class="btn btn-sm btn-primary">+ New</button>';
    out += '</div>';

    out += '<div class="pa2">';
    out += '<input id="input-search" class="input-search w-100 pa1 f6 br2 ba b--silver" ';
    out += 'placeholder="Search..." value="${escapeAttr(s.query)}">';
    out += '</div>';

    out += '<div class="flex-auto overflow-y-auto">';
    if (items.length == 0) {
      out += '<p class="pa2 f6 gray i">${s.notes.length == 0 ? "No notes yet." : "No matches."}</p>';
    }
    for (note in items) {
      var active = note.id == s.selectedId ? "bg-silver" : "";
      var title = note.title != "" ? shorten(note.title, 32) : "Untitled";
      var preview = shorten(firstLine(note.body), 40);
      out += '<div class="note-item pa2 bb b--moon-gray pointer ${active}" data-id="${note.id}">';
      out += '<div class="f6 fw5">${escape(title)}</div>';
      out += '<div class="f7 gray truncate">${escape(preview)}</div>';
      out += '</div>';
    }
    out += '</div>';
    return out;
  }

  public override function bind():Void {
    #if js
    var btn = getElement().querySelector("#btn-new");
    if (btn != null) btn.addEventListener("click", (_) -> {
      store.add("Untitled", "");
      store.select(store.notes()[0].id);
    });

    var input = getElement().querySelector("#input-search");
    if (input != null) {
      var el = cast(input, js.html.InputElement);
      el.addEventListener("input", (_) -> store.search(el.value));
    }

    var items = getElement().querySelectorAll(".note-item");
    for (i in 0...items.length) {
      var el = cast(items.item(i), Element);
      el.addEventListener("click", (_) -> {
        var id = el.getAttribute("data-id");
        if (id != null) store.select(id);
      });
    }
    #end
  }

  function filterNotes(notes:Array<Note>, q:String):Array<Note> {
    if (q == "") return notes;
    return [for (n in notes)
      if (n.title.toLowerCase().indexOf(q) >= 0 || n.body.toLowerCase().indexOf(q) >= 0) n
    ];
  }

  function shorten(s:String, n:Int):String {
    return s.length > n ? s.substr(0, n - 1) + "…" : s;
  }

  function firstLine(s:String):String {
    var idx = s.indexOf("\n");
    return idx >= 0 ? s.substr(0, idx) : s;
  }

  function escape(s:String):String {
    s = StringTools.replace(s, "&", "&amp;");
    s = StringTools.replace(s, "<", "&lt;");
    s = StringTools.replace(s, ">", "&gt;");
    s = StringTools.replace(s, "\"", "&quot;");
    return s;
  }

  function escapeAttr(s:String):String {
    return StringTools.replace(s, "\"", "&quot;");
  }
}
