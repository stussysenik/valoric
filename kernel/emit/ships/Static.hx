package kernel.emit.ships;

import kernel.emit.Target;
import kernel.emit.Target.Unit;

// The identity row: a directory a file server can serve, and nothing above it.
// No manifest, no dependency, no step between the emit and the URL.
//
// What it adds is the one thing the frames cannot add for themselves — the
// entry document that *loads* the units beside it. A skin that hoists
// declarations answers a stylesheet, and until something links it the page
// wears classes nothing defines.
//
// The branch below reads the frame's extension, not its name: a frame whose
// unit is already a document has its body wrapped in the envelope, and one
// whose unit is a component gets a document that mounts it. That is a property
// of the output, so a sixth frame is placed by what it emits rather than by a
// row added here.
class Static implements kernel.emit.Ship {
  public function new() {}

  public function name(): String return "static";

  public function project(t: Target, us: Array<Unit>): Array<Unit> {
    var head = [for (u in us) if (ends(u.path, ".css")) '<link rel="stylesheet" href="${u.path}">'];
    if (t.ext() == ".html") {
      return [
        for (u in us)
          ends(u.path, ".html") ? {path: u.path, body: doc(head, u.body)} : u
      ];
    }
    // The entry is the frame's own unit — the first one written in its own
    // language. A frame that answers a project writes it first (Next's page
    // leads its layout), so the order the frame chose is the order read here.
    var entry: Null<String> = null;
    for (u in us) if (ends(u.path, t.ext())) { entry = u.path; break; }
    var mount = '<div id="root"></div>\n'
      + (entry == null ? "" : '<script type="module" src="$entry"></script>\n');
    return us.concat([{path: "index.html", body: doc(head, mount)}]);
  }

  // The envelope. It carries no title and no language: both are the document's
  // to state and this row was handed units, not a document — a name invented
  // here would be a string no creation authored.
  static function doc(head: Array<String>, body: String): String {
    var b = new StringBuf();
    b.add("<!doctype html>\n<html>\n<meta charset=\"utf-8\">\n");
    b.add('<meta name="viewport" content="width=device-width, initial-scale=1">\n');
    for (l in head) { b.add(l); b.add("\n"); }
    b.add("<body>\n");
    b.add(body);
    b.add("</body>\n</html>\n");
    return b.toString();
  }

  static inline function ends(s: String, x: String): Bool {
    return StringTools.endsWith(s, x);
  }
}
