package store;

typedef NotesState = {
  notes:Array<Note>,
  selectedId:Null<String>,
  query:String
}

// Notes store — the app's single source of truth.
// Wraps a Store<NotesState> with intent-level mutations.
class NotesStore {
  var store:Store<NotesState>;

  public function new() {
    store = new Store<NotesState>({notes: [], selectedId: null, query: ""});
  }

  public function state():NotesState return store.get();
  public function notes():Array<Note> return store.get().notes;
  public function selectedId():Null<String> return store.get().selectedId;
  public function query():String return store.get().query;

  public function selected():Null<Note> {
    var s = store.get();
    for (n in s.notes) if (n.id == s.selectedId) return n;
    return null;
  }

  public function subscribe(fn:NotesState -> Void):Void -> Void {
    return store.subscribe(fn);
  }

  public function add(title:String, body:String):String {
    var id = Std.string(Math.floor(Math.random() * 1e15));
    var now = Date.now().getTime();
    var note:Note = {id: id, title: title, body: body, created: now, updated: now};
    store.update((s) -> {
      var notes = [note].concat(s.notes);
      return {notes: notes, selectedId: id, query: s.query};
    });
    return id;
  }

  public function updateNote(id:String, title:String, body:String):Void {
    store.update((s) -> {
      var notes = [for (n in s.notes)
        if (n.id == id) {id: n.id, title: title, body: body, created: n.created, updated: Date.now().getTime()} else n
      ];
      return {notes: notes, selectedId: s.selectedId, query: s.query};
    });
  }

  public function select(id:Null<String>):Void {
    store.update((s) -> {notes: s.notes, selectedId: id, query: s.query});
  }

  public function remove(id:String):Void {
    store.update((s) -> {
      var notes = [for (n in s.notes) if (n.id != id) n];
      var selectedId = s.selectedId == id ? null : s.selectedId;
      return {notes: notes, selectedId: selectedId, query: s.query};
    });
  }

  public function search(query:String):Void {
    store.update((s) -> {notes: s.notes, selectedId: s.selectedId, query: query});
  }
}
