package tests;

// The instrument behind the computed-style equality leg. A skin decides where a
// declaration is written, never what it is, so the three rows are one
// appearance or one of them is the defect — and appearance is a property of a
// layout engine, not of the bytes, which is the one claim the rest of the emit
// gate cannot answer from disk.
//
// What it writes is one probe page over a whole shipped tree: every project in
// it in an iframe of a fixed box, plus the two things a browser needs before a
// comparison over them means anything.
//
//   1. The token pack, injected into every frame. Every declaration the skins
//      write resolves through `var(--…)`, and the pack is nobody's emitted unit
//      (Q-swap-4) — so without it every row computes to the same unset value
//      and the three dumps match vacuously. `Site.css` is the one derivation,
//      the same one the served page reads, so the probe paints what a host
//      serving the pack paints.
//   2. The walk: every element of every frame in document order, every property
//      the engine exposes, written back into the page as text so `--dump-dom`
//      carries it out.
//
// One page per tree rather than one per project is what keeps the leg's cost a
// browser launch per skin instead of per project — three launches for all 125
// documents, which is why the leg reads the whole corpus rather than the one
// document the spec's scenario names. Each project stays in its own frame
// because `sheet` names classes off the document: two documents in one page
// would style each other under one row and not under the others, and the leg
// would red on the harness rather than on the paint.
class Computed {
  static final TOKENS = "ds/tokens.json";

  static function main() {
    var dir = Sys.args()[0];
    if (dir == null) {
      Sys.println("computed: <shipped-tree>");
      Sys.exit(2);
    }
    var names = sys.FileSystem.readDirectory(dir);
    names.sort(Reflect.compare);
    // The frame whose unit is already a document. The other four ship an entry
    // that mounts a component from source, and no bundler stands in the tree —
    // a browser given `App.svelte` renders an empty body, and three empty
    // bodies compare equal while proving nothing. Named here rather than
    // silently averaged into the count.
    var docs = [for (n in names)
      if (StringTools.endsWith(n, ".html") && sys.FileSystem.exists('$dir/$n/index.html')) n];
    if (docs.length == 0) {
      Sys.println('computed: no project under $dir holds an index.html — the tree was emitted under no ship');
      Sys.exit(2);
    }

    var pack = kernel.eval.Site.css(haxe.Json.parse(sys.io.File.getContent(TOKENS)));
    var frames = [for (d in docs)
      '<iframe src="$d/index.html" width="1280" height="900" frameborder="0"></iframe>'];

    sys.io.File.saveContent('$dir/probe.html',
      "<!doctype html>\n<meta charset=\"utf-8\">\n<body>\n"
      + frames.join("\n") + "\n"
      + "<script id=\"pack\" type=\"text/plain\">" + pack + "</script>\n"
      + walk(docs) + "\n</body>\n");
    Sys.println('$dir/probe.html (${docs.length} projects)');
  }

  // The reader. Held here as one string so its bytes are identical beside all
  // three rows: a dump has to differ because the paint differs, never because
  // the instrument reading it differs.
  //
  // The row is sorted because the engine enumerates the longhands in a fixed
  // order but the custom properties in a hash order — measured: two runs over
  // the same pack put `--paper-10` in two places. Sorting keeps every custom
  // property inside the comparison (a skin that set one is still caught)
  // without the dump reporting a hash table as a difference in paint.
  static function walk(docs: Array<String>): String {
    return '<script>\n'
      + 'var NAMES = ' + haxe.Json.stringify(docs) + ';\n'
      + 'addEventListener("load", function () {\n'
      + '  var pack = document.getElementById("pack").textContent, out = [];\n'
      + '  var fs = document.getElementsByTagName("iframe");\n'
      + '  for (var f = 0; f < fs.length; f++) {\n'
      + '    var w = fs[f].contentWindow, d = w.document;\n'
      + '    var s = d.createElement("style");\n'
      + '    s.textContent = pack;\n'
      + '    d.head.insertBefore(s, d.head.firstChild);\n'
      + '    var i = 0;\n'
      + '    (function step(e) {\n'
      + '      var c = w.getComputedStyle(e), r = [];\n'
      + '      for (var j = 0; j < c.length; j++) r.push(c[j] + ":" + c.getPropertyValue(c[j]));\n'
      + '      r.sort();\n'
      + '      out.push(NAMES[f] + " " + i + " " + e.tagName + " " + r.join(";"));\n'
      + '      i++;\n'
      + '      for (var k = 0; k < e.children.length; k++) step(e.children[k]);\n'
      + '    })(d.body);\n'
      + '  }\n'
      + '  document.body.textContent = "";\n'
      + '  var p = document.createElement("pre");\n'
      + '  p.id = "dump";\n'
      + '  document.body.appendChild(p);\n'
      + '  p.textContent = out.join("\\n");\n'
      + '});\n'
      + '</script>';
  }
}
