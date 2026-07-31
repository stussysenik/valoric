package;

import kernel.eval.Eval;
import kernel.ir.Parse;
import kernel.eval.Site;

// Renders the corpus sites through the web seam so a build can be looked at.
// Every file here comes out of Eval.renderPage — the same call `GET /c/<c>`
// will make — so what is reviewed on disk is what a served creation is.
// Run: haxe -cp . -cp tasks --run Pub
class Pub {
  static final OUT = "bin/site";

  static function main() {
    var tokens = sys.io.File.getContent("ds/tokens.json");
    // Overlays are the design system's own pre-built variations: modes
    // (stylistic shifts of the base pack) and themes (colour-only overlays).
    // A docs document inherits the base pack when no overlay is named.
    var overlays = [
      "",           // base — no overlay
      "essential",  // ds/modes/essential.json
      "brutal",     // ds/modes/brutal.json
      "clay",       // ds/modes/clay.json
      "editorial",  // ds/modes/editorial.json
      "dusk",       // ds/themes/dusk.json
      "violet",     // ds/themes/violet.json
      "press",      // ds/themes/press.json
    ];
    var langs = ["", "es", "zh", "ar"];
    var made: Array<String> = [];

    // Every corpus doc through every overlay in its base language.
    for (docName in ["cargo", "field", "brand", "studio"]) {
      for (o in overlays) made.push(emit(docName, tokens, o, ""));
    }
    // Todos is refused (it carries controls), so one rendering is enough.
    made.push(emit("todos", tokens, "", ""));
    // The applications: one page per screen, linked to each other, so a
    // multi-screen creation can be walked with scripting off.
    for (docName in ["menu", "feed"]) for (o in overlays) for (n in emitAll(docName, tokens, o)) made.push(n);

    index(made, tokens);
    Sys.println('${made.length} pages -> $OUT');
  }

  // A list of what was rendered, so a build can be walked. This is a factory
  // artifact under bin/, not a product surface — it links files and says
  // nothing else.
  static function index(made: Array<String>, tokens: String): Void {
    var b = new StringBuf();
    b.add('<!doctype html>\n<meta charset="utf-8">\n<title>Sites</title>\n<style>\n');
    b.add(kernel.eval.Site.css(haxe.Json.parse(tokens)));
    b.add("*{box-sizing:border-box;margin:0}body{background:var(--semantic-surface-desk);"
      + "color:var(--semantic-text-primary);font:var(--type-0);padding:var(--wb-margin-page)}"
      + "a{display:block;height:var(--wb-row);color:var(--semantic-grammar);"
      + "font:var(--type-mono_1);text-decoration:none}\n");
    b.add('</style>\n<body>\n');
    for (name in made) b.add('<a href="$name">$name</a>\n');
    b.add('</body>\n');
    sys.io.File.saveContent('$OUT/index.html', b.toString());
  }

  // A routed document is emitted as a directory of pages named by screen, so
  // the link a page carries — `<screen>.html` — resolves beside it.
  static function emitAll(doc: String, tokens: String, overlay: String): Array<String> {
    var state = sys.io.File.getContent('kernel/corpus/$doc.json');
    var screens = switch Parse.parseApp(state) {
      case PApp(a): [for (r in Site.routes(a)) for (s in r.screens) s];
      case PRefusal(_): [];
    };
    if (screens.length == 0) return [emit(doc, tokens, overlay, "")];
    var tag = overlay == "" ? "base" : overlay;
    var dir = '$doc.$tag.en';
    if (!sys.FileSystem.exists('$OUT/$dir')) sys.FileSystem.createDirectory('$OUT/$dir');
    var out: Array<String> = [];
    for (s in screens) {
      var html = Eval.renderPage(state, tokens, overlayJson(overlay), null, doc, s);
      sys.io.File.saveContent('$OUT/$dir/$s.html', html);
      out.push('$dir/$s.html');
    }
    return out;
  }

  static function emit(doc: String, tokens: String, overlay: String, lang: String): String {
    var state = sys.io.File.getContent('kernel/corpus/$doc.json');
    var ht = overlayJson(overlay);
    var html = Eval.renderPage(state, tokens, ht,
      pack('kernel/corpus/lang/$lang.json', lang), doc);
    var tag = overlay == "" ? "base" : overlay;
    var name = doc + "." + tag + "." + (lang == "" ? "en" : lang) + ".html";
    sys.io.File.saveContent('$OUT/$name', html);
    return name;
  }

  // The overlay is a token pack — the base themes/ and modes/ both carry the
  // same shape. The two directories are loadable data (D55): a new one is a
  // file, never a branch here.
  static function overlayJson(key: String): Null<String> {
    if (key == "") return null;
    var mode = try sys.io.File.getContent('ds/modes/$key.json') catch (_) null;
    if (mode != null) return mode;
    return try sys.io.File.getContent('ds/themes/$key.json') catch (_) null;
  }

  static function pack(path: String, key: String): String {
    return key == "" ? null : sys.io.File.getContent(path);
  }
}
