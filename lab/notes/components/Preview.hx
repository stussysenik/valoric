package components;

import component.Component;
import store.NotesStore;
import md.Markdown;

// Preview — renders the selected note's markdown to HTML.
class Preview extends Component {
  var store:NotesStore;

  public function new(store:NotesStore) {
    super("div", "flex-auto pa3 overflow-y-auto f5 lh-copy");
    this.store = store;
  }

  public override function render():String {
    var note = store.selected();
    if (note == null) {
      return '<div class="gray i">Preview.</div>';
    }
    return Markdown.render(note.body);
  }
}
