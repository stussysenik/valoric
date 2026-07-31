package kernel.eval;

import kernel.eval.Eval.Rt;
import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// Language pack: the code and writing direction the document is served in, and
// the strings that stand in for its authored text, keyed by node id. A node the
// pack does not name keeps the string the document carries, so a partial
// translation renders rather than refuses.
@:structInit class Lang {
  public var code: String = "en";
  public var dir: String = "ltr";
  public var txt: Map<String, String> = new Map();
}

// The web target. A creation is served as one self-contained document: the
// token pack inlined as custom properties, the view tree as elements, nothing
// fetched. Pure and total on every target — no file read, no clock, no
// randomness — so the same state yields the same bytes under interp, js and
// cpp.
//
// The page admits the editorial subset of the IR (stack, text, each). A
// button or an input is refused rather than drawn, because a control in a
// served page has no runtime behind it and a control that does not act is a
// dead control (D44). The refusal names the node, so the document is fixed at
// its source instead of the page growing a second evaluator.
class Site {
  public static function readLang(json: String): Lang {
    if (json == null || StringTools.trim(json) == "") return ({} : Lang);
    var d: Dynamic = haxe.Json.parse(json);
    var txt = new Map<String, String>();
    var t = Reflect.field(d, "txt");
    if (t != null) for (k in Reflect.fields(t)) txt.set(k, Std.string(Reflect.field(t, k)));
    var code = Reflect.field(d, "code");
    var dir = Reflect.field(d, "dir");
    return {
      code: code == null ? "en" : Std.string(code),
      dir: dir == null ? "ltr" : Std.string(dir),
      txt: txt
    };
  }

  // The one node kind check the web target adds. Null when the document is
  // servable, the refusal naming the first control otherwise. Walk order is
  // the document's own, so the refusal is stable. A runtime page carries the
  // evaluator, so a control has something to press against and passes; a
  // static page has none, and drawing one would be a dead control (D44).
  public static function check(a: App, runtime: Bool = false): Null<Refusal> {
    return runtime && live() ? null : walkCheck(a.root.k, a.root.id, "root", routers(a));
  }

  // The cells a router reads. A set into one of them is navigation, which the
  // page serves as a link; every other button is still a dead control.
  public static function routers(a: App): Map<String, Bool> {
    var out = new Map<String, Bool>();
    walkRouters(a.root.k, out);
    return out;
  }

  static function walkRouters(k: NodeKind, out: Map<String, Bool>): Void {
    switch k {
      case NScreen(at, kids):
        out.set(at, true);
        for (kid in kids) walkRouters(kid.k, out);
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids):
        for (kid in kids) walkRouters(kid.k, out);
      case NText(_) | NImg(_, _) | NButton(_, _) | NInput(_, _):
    }
  }

  // Every router with its screens in fractional order; empty when the document
  // has none. One page is emitted per screen, so a router-free document keeps
  // the single page it emits today.
  public static function routes(a: App): Array<{at: CellId, screens: Array<String>}> {
    var out = [];
    walkRoutes(a.root.k, out);
    return out;
  }

  static function walkRoutes(k: NodeKind, out: Array<{at: CellId, screens: Array<String>}>): Void {
    switch k {
      case NScreen(at, kids):
        out.push({at: at, screens: [for (kid in ordered(kids)) kid.id]});
        for (kid in kids) walkRoutes(kid.k, out);
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids):
        for (kid in kids) walkRoutes(kid.k, out);
      case NText(_) | NImg(_, _) | NButton(_, _) | NInput(_, _):
    }
  }

  static function walkCheck(k: NodeKind, id: NodeId, path: String,
      nav: Map<String, Bool>): Null<Refusal> {
    return switch k {
      case NButton(_, act) if (navTo(act, nav) != null): null;
      case NButton(_, _) | NInput(_, _):
        ({
          gate: G2Graph,
          path: path,
          msg: 'a page serves the view, so "${id}" cannot be a ${Ir.kindName(k)} — the web target carries stack, text and each'
        } : Refusal);
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids): {
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        for (kid in sorted) {
          var r = walkCheck(kid.k, kid.id, '$path.$id', nav);
          if (r != null) return r;
        }
        null;
      }
      case NText(_) | NImg(_, _): null;
    }
  }

  // The screen a button navigates to, or null when it is not navigation.
  static function navTo(act: ActionData, nav: Map<String, Bool>): Null<String> {
    return switch act {
      case ASet(cell, VStr(to)) if (nav.exists(cell)): to;
      case _: null;
    }
  }

  // The document. `creation` is the content address the page is served under;
  // it is written onto the root so a fetched page names what it came from.
  // When `runtime` is true, controls are accepted and the kernel.js script
  // is embedded, making the page interactive.
  public static function html(rt: Rt, look: Dynamic, lang: Lang, creation: String, runtime: Bool = false): String {
    // A build that embedded no evaluator has no runtime to serve. The flag
    // asks; the resource decides — so `runtime` never draws a control the
    // page cannot animate.
    var run = runtime && live();
    var b = new StringBuf();
    b.add('<!doctype html>\n<html lang="');
    b.add(esc(lang.code));
    b.add('" dir="');
    b.add(esc(lang.dir));
    b.add('" data-valoric-creation="');
    b.add(esc(creation));
    b.add('">\n<meta charset="utf-8">\n');
    b.add(VIEWPORT);
    b.add('<title>');
    b.add(esc(title(rt, lang)));
    b.add('</title>\n<style>\n');
    b.add(css(look));
    b.add(frame());
    if (run) b.add(runtimeCss());
    b.add('</style>\n<body>\n');
    b.add(node(rt, rt.app.root.k, rt.app.root.id, rt.app.root.style, lang, null, 0,
               routers(rt.app), run));
    if (run) {
      b.add(STATUS);
      b.add('<script>\n');
      b.add(kernelJs());
      b.add('</script>\n');
      b.add('<script>\n');
      b.add(bootstrapJs(rt));
      b.add('</script>\n');
    }
    b.add('</body>\n</html>\n');
    return b.toString();
  }

  // A refused document is still served, as the refusal: the same frame, the
  // sentence the gate wrote, and nothing drawn. A blank page would hide which
  // of the two it was.
  public static function refused(r: Refusal, look: Dynamic, lang: Lang, creation: String): String {
    var b = new StringBuf();
    b.add('<!doctype html>\n<html lang="');
    b.add(esc(lang.code));
    b.add('" dir="');
    b.add(esc(lang.dir));
    b.add('" data-valoric-creation="');
    b.add(esc(creation));
    b.add('">\n<meta charset="utf-8">\n');
    b.add(VIEWPORT);
    b.add('<title>Refused</title>\n<style>\n');
    b.add(css(look));
    b.add(frame());
    b.add('</style>\n<body>\n<p style="color:var(--semantic-refusal)">');
    b.add(esc(r.render()));
    b.add('</p>\n</body>\n</html>\n');
    return b.toString();
  }

  // A document is named by the string its first text node carries: the page
  // takes its title from the page, never from a field the IR does not have.
  static function title(rt: Rt, lang: Lang): String {
    var found = firstText(rt, rt.app.root.k, rt.app.root.id, lang);
    return found == null ? "" : found;
  }

  static function firstText(rt: Rt, k: NodeKind, id: NodeId, lang: Lang): Null<String> {
    return switch k {
      case NText(_): text(rt, id, lang, null);
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids): {
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        for (kid in sorted) {
          var t = firstText(rt, kid.k, kid.id, lang);
          if (t != null && t != "") return t;
        }
        null;
      }
      case NScreen(at, kids): {
        var only = Eval.shownKid(rt, at, kids);
        only == null ? null : firstText(rt, only.k, only.id, lang);
      }
      case NButton(_, _) | NInput(_, _) | NImg(_, _): null;
    }
  }

  // One element per node. Indentation is the tree's depth so a served page
  // reads as the document it came from. When `runtime` is true the controls
  // are drawn too; the element id is the node id the evaluator addresses, so
  // identity has one home on the page rather than an attribute beside it.
  static function node(rt: Rt, k: NodeKind, id: NodeId, st: Style, lang: Lang,
                       item: Null<Val>, d: Int, nav: Map<String, Bool>,
                       runtime: Bool = false): String {
    var pad = ind(d);
    // An id is unique in the document, so a repeated row scopes every node it
    // renders — not only the one the repeater names. The authored id still
    // addresses the edge and the language pack; only the element carries the
    // scoped one.
    var eid = esc(item == null ? id : scoped(id, item));
    return switch k {
      case NText(_): {
        var body = esc(text(rt, id, lang, item));
        '$pad<p id="$eid"${style(st)}>$body</p>\n';
      }
      case NStack(dir, gap, kids): {
        var b = new StringBuf();
        b.add('$pad<div id="$eid"${style(st, flex(dir, gap))}>\n');
        for (kid in ordered(kids)) b.add(node(rt, kid.k, kid.id, kid.style, lang, item, d + 1, nav, runtime));
        b.add('$pad</div>\n');
        b.toString();
      }
      case NEach(src, kids): {
        var b = new StringBuf();
        b.add('$pad<div id="$eid"${style(st, flex(DV, Within))}>\n');
        for (row in items(rt, src)) {
          for (kid in ordered(kids))
            b.add(node(rt, kid.k, kid.id, kid.style, lang, row, d + 1, nav, runtime));
        }
        b.add('$pad</div>\n');
        b.toString();
      }
      case NGrid(cols, gap, kids): {
        var b = new StringBuf();
        b.add('$pad<div id="$eid" class="g${Ir.colsName(cols)}"${style(st, grid(gap))}>\n');
        for (kid in ordered(kids)) b.add(node(rt, kid.k, kid.id, kid.style, lang, item, d + 1, nav, runtime));
        b.add('$pad</div>\n');
        b.toString();
      }
      case NImg(src, alt): {
        var a = lang.txt.exists(id) ? lang.txt.get(id) : alt;
        '$pad<img id="$eid" src="${esc(src)}" alt="${esc(a)}"${style(st)}>\n';
      }
      case NScreen(_, kids) if (Eval.shownKid(rt, atOf(k), kids) != null): {
        var only = Eval.shownKid(rt, atOf(k), kids);
        var b = new StringBuf();
        b.add('$pad<div id="$eid"${style(st, flex(DV, Within))}>\n');
        b.add(node(rt, only.k, only.id, only.style, lang, item, d + 1, nav, runtime));
        b.add('$pad</div>\n');
        b.toString();
      }
      // A navigation is a link between the pages the screens were emitted as,
      // so a served multi-screen app navigates with no script. A runtime page
      // switches the screen in place, so it keeps the button.
      case NButton(_, act) if (!runtime && navTo(act, nav) != null): {
        var body = esc(label(rt, id, lang, item));
        '$pad<a id="$eid" href="${esc(navTo(act, nav))}.html"${style(st)}>$body</a>\n';
      }
      case NButton(_, _): {
        if (!runtime) return "";
        var body = esc(label(rt, id, lang, item));
        '$pad<button id="$eid"${style(st)}>$body</button>\n';
      }
      case NInput(cell, placeholder): {
        if (!runtime) return "";
        var v = Eval.cellVal(rt, cell);
        var val = v != null ? switch v { case VStr(s): esc(s); case _: ""; } : "";
        '$pad<input id="$eid" placeholder="${esc(placeholder)}" value="$val"${style(st)}>\n';
      }
      // check() refuses a screen with no opened kid before html() is reached.
      case NScreen(_, _): "";
    }
  }

  static function atOf(k: NodeKind): CellId {
    return switch k { case NScreen(at, _): at; case _: ""; };
  }

  static function scoped(id: NodeId, item: Val): NodeId {
    return switch Ir.resolve(item, [PField("key")]) {
      case VStr(k): Ir.scopeId(id, k);
      case _: id;
    }
  }

  static function items(rt: Rt, src: CellId): Array<Val> {
    return switch rt.cells.get(src) { case VList(_, its): its; case _: []; };
  }

  static function ordered(kids: Array<ChildEntry>): Array<ChildEntry> {
    var sorted = kids.copy();
    sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
    return sorted;
  }

  // The string a text node shows: the language pack's, or the one the
  // evaluated document holds. A repeated row reads its field first — the
  // pack keys the authored node, and a row's text is data, not chrome.
  static function text(rt: Rt, id: NodeId, lang: Lang, item: Null<Val>): String {
    var live = Eval.fieldSlot(rt, id, SText, item);
    if (live != null) return live;
    if (lang.txt.exists(id)) return lang.txt.get(id);
    var held = rt.slots.get(Eval.seat(id, SText));
    return held == null ? "" : held;
  }


  // A link carries the button's label, which sits in its own slot.
  static function label(rt: Rt, id: NodeId, lang: Lang, item: Null<Val>): String {
    var live = Eval.fieldSlot(rt, id, SLabel, item);
    if (live != null) return live;
    if (lang.txt.exists(id)) return lang.txt.get(id);
    var held = rt.slots.get(Eval.seat(id, SLabel));
    return held == null ? "" : held;
  }

  // A row wraps. Side by side is the author's intent while the width holds;
  // past it the alternative is a page that scrolls sideways, which no
  // document intends. A pair that fits never reaches the second line.
  static function flex(dir: Dir, gap: SpaceRank): String {
    var d = dir == DH ? "row;flex-wrap:wrap" : "column";
    return 'display:flex;flex-direction:$d;gap:var(--space-${Ir.rankName(gap)})';
  }

  // The column count rides on the class, not on the declaration: an inline
  // grid-template-columns outranks every rule, so a page carrying one could
  // not narrow. Gap stays inline — it is spacing, and spacing does not
  // collapse.
  static function grid(gap: SpaceRank): String {
    return 'gap:var(--space-${Ir.rankName(gap)})';
  }

  static function style(st: Style, ?lead: String): String {
    var own = Scale.cssOf(st);
    var all = lead == null ? own : (own == "" ? lead : '$lead;$own');
    // A measure is a column, and a column sits in its page. `max-width` on
    // its own flushes the box to the start, which reads as a centred
    // paragraph pinned to the left edge — the defect the Align enum's own
    // comment names, in the other axis.
    switch st.measure {
      case Some(MeFull) | None:
      case Some(_): all = all == "" ? "margin-inline:auto" : '$all;margin-inline:auto';
    }
    return all == "" ? "" : ' style="${esc(all)}"';
  }

  static function ind(d: Int): String {
    var b = new StringBuf();
    for (_ in 0...d) b.add("  ");
    return b.toString();
  }

  // Text and attribute values go through one escape. The page never
  // interpolates a string it did not escape.
  public static function esc(s: String): String {
    var out = new StringBuf();
    for (i in 0...s.length) {
      var c = s.charAt(i);
      switch c {
        case "&": out.add("&amp;");
        case "<": out.add("&lt;");
        case ">": out.add("&gt;");
        case '"': out.add("&quot;");
        case "'": out.add("&#39;");
        default: out.add(c);
      }
    }
    return out.toString();
  }

  // Without this a phone lays the document out at 980px and scales it down,
  // so every served page arrives zoomed out.
  static final VIEWPORT = '<meta name="viewport" content="width=device-width, initial-scale=1">\n';

  // The two widths a column count collapses at. A media query cannot read a
  // custom property, so these are the one place the scale is written as a
  // number; they sit on the measure ramp (narrow 34rem, text 44rem).
  static final NARROW = "34rem";
  static final MID = "52rem";

  // The evaluator, compiled for the browser and carried as resource bytes:
  // `--resource bin/kernel.js@kernelrt` on whichever build serves pages. The
  // runtime a creation runs on is the kernel it was made with (D86) — one
  // evaluator, two hosts, never a second semantics written in JS.
  static final RT_RES = "kernelrt";

  // The refusal strip. Hidden until a gate writes into it, so a page that
  // never refuses never shows a bar.
  static final STATUS = '<div id="valoric-status" style="position:fixed;bottom:var(--space-unit);'
    + 'left:var(--space-unit);right:var(--space-unit);padding:var(--space-micro) var(--space-inline);'
    + 'background:var(--semantic-surface-raised);color:var(--semantic-refusal);'
    + 'font:var(--type-mono_1);border-radius:var(--radius-s);display:none"></div>\n';

  public static function live(): Bool {
    return haxe.Resource.getString(RT_RES) != null;
  }

  static function kernelJs(): String {
    var js = haxe.Resource.getString(RT_RES);
    return js == null ? "" : noClose(js);
  }

  // `</script` can only stand inside a string or a regex in JS source, and the
  // escape is legal in both — so splitting it is safe everywhere and keeps a
  // script that talks about pages from closing the page it rides in. The
  // evaluator emits HTML, so it carries the sequence itself.
  static function noClose(js: String): String {
    return StringTools.replace(js, "</script", "<\\/script");
  }

  // The document the page was folded from, handed back to the evaluator so
  // the served DOM and the runtime start from one state rather than two. The
  // bytes are the canonical serialization — the same thing the ledger stores
  // and the workbench parses, so a page cannot boot a document that would
  // refuse.
  static function bootstrapJs(rt: Rt): String {
    return 'window.addEventListener("load",function(){V.init(${jsStr(Ser.serializeApp(rt.app))})});\n';
  }

  // A JS string literal safe inside a <script>: JSON quoting handles the
  // escapes, and `</` is split so the document text can never close the tag
  // that carries it.
  static function jsStr(s: String): String {
    return noClose(haxe.Json.stringify(s));
  }

  // The controls a static page has no rules for. Chrome-free: a served
  // creation wears the document's own tokens, so a button is surface, text
  // and radius from the same pack the page already inlined.
  static function runtimeCss(): String {
    var b = new StringBuf();
    b.add("button,input{font:var(--type-0);color:var(--semantic-text-primary);"
      + "background:var(--semantic-surface-raised);border:var(--hairline-w) solid var(--semantic-hairline);"
      + "border-radius:var(--radius-s);padding:var(--space-micro) var(--space-inline)}\n");
    b.add("button{cursor:pointer}\n");
    b.add("button:active{background:var(--semantic-grammar-soft)}\n");
    b.add("input{width:100%}\n");
    b.add("button:focus-visible,input:focus-visible{outline:var(--focus-ring);outline-offset:2px}\n");
    return b.toString();
  }

  // The served page's own frame: a reset, the text defaults, and the column
  // rules the grid classes resolve against. The page gutter is the
  // document's own `pad` — a served creation never wears a workbench token.
  static function frame(): String {
    var b = new StringBuf();
    b.add("*{box-sizing:border-box;margin:0;padding:0}\n");
    b.add("body{background:var(--semantic-surface-desk);color:var(--semantic-text-primary);"
      + "font:var(--type-0);-webkit-font-smoothing:antialiased}\n");
    b.add("p{margin:0}\n");
    b.add("img{display:block;width:100%;height:auto}\n");
    // Derived from the enum, so a new column count cannot be added without
    // its rule and its two collapses.
    for (c in Ir.cols)
      b.add('.g${Ir.colsName(c)}{display:grid;grid-template-columns:repeat(${Ir.colsCount(c)},minmax(0,1fr))}\n');
    var mid = [for (c in Ir.cols) if (Ir.colsCount(c) > 2) '.g${Ir.colsName(c)}'];
    var all = [for (c in Ir.cols) '.g${Ir.colsName(c)}'];
    b.add('@media (max-width:$MID){${mid.join(",")}{grid-template-columns:repeat(2,minmax(0,1fr))}}\n');
    b.add('@media (max-width:$NARROW){${all.join(",")}{grid-template-columns:1fr}}\n');
    return b.toString();
  }

  // A theme is an overlay, not a second pack: it names only the tokens it
  // changes and inherits the rest, so the key set stays the base pack's and a
  // theme can never introduce a token no surface knows. Merge is deep on
  // objects and replacing on leaves.
  public static function pack(base: Dynamic, over: Dynamic): Dynamic {
    if (over == null) return base;
    // Only a nested pack merges; a leaf replaces. Reflect.isObject is true of
    // a string, so it cannot make this call — a hex value merged as an object
    // flattens to an empty one and the token silently disappears.
    if (!bag(base) || !bag(over)) return over;
    var out: Dynamic = {};
    for (k in Reflect.fields(base)) Reflect.setField(out, k, Reflect.field(base, k));
    for (k in Reflect.fields(over)) {
      var b = Reflect.field(base, k);
      var o = Reflect.field(over, k);
      Reflect.setField(out, k, b == null ? o : pack(b, o));
    }
    return out;
  }

  static function bag(v: Dynamic): Bool {
    return Type.typeof(v) == TObject;
  }

  // Base pack bytes merged with a theme's, ready for css(). The theme is
  // loadable data (D55): a new one is a file, never a branch here.
  public static function themed(tokens: String, theme: String): Dynamic {
    var base = haxe.Json.parse(tokens);
    if (theme == null || StringTools.trim(theme) == "") return base;
    return pack(base, haxe.Json.parse(theme));
  }

  // The token pack rendered as custom properties. This is the single
  // derivation behind both `ds/valoric.css` and every served page, so a token
  // added once reaches the stylesheet and the web target together.
  public static function css(data: Dynamic): String {
    var lines: Array<String> = [];

    var ramps = ["paper", "ink", "blue", "amber", "green", "red"];
    for (r in ramps) {
      var obj: Dynamic = Reflect.field(data, r);
      for (k in Reflect.fields(obj))
        lines.push('  --$r-$k: ${Reflect.field(obj, k)};');
    }
    lines.push('  --grid-dot: ${Reflect.field(data, "grid-dot")};');

    // Platform stacks lead: -apple-system / ui-monospace resolve to the
    // OS face (SF Pro, SF Mono on macOS). The keywords stay unquoted —
    // quoted they become literal family names and never resolve. The
    // named family covers machines where the keyword maps elsewhere.
    var type = Reflect.field(data, "type");
    lines.push('  --type-sans: -apple-system, BlinkMacSystemFont, "${Reflect.field(type, "sans")}", ui-sans-serif, system-ui, sans-serif;');
    lines.push('  --type-mono: ui-monospace, "${Reflect.field(type, "mono")}", SFMono-Regular, Menlo, monospace;');
    lines.push('  --type-serif: "${Reflect.field(type, "serif")}", ui-serif, Georgia, serif;');

    var scale = Reflect.field(type, "scale");
    for (k in Reflect.fields(scale)) {
      var s = Reflect.field(scale, k);
      var w = Reflect.field(s, "w");
      var sz = Reflect.field(s, "s");
      var lh = Reflect.field(s, "l");
      var family = (StringTools.startsWith(k, "mono")) ? "var(--type-mono)" : "var(--type-sans)";
      lines.push('  --type-$k: $w ${sz}px/${lh}px $family;');
    }

    var space = Reflect.field(data, "space");
    for (k in Reflect.fields(space))
      lines.push('  --space-$k: ${Reflect.field(space, k)}px;');

    var radius = Reflect.field(data, "radius");
    for (k in Reflect.fields(radius))
      lines.push('  --radius-$k: ${Reflect.field(radius, k)}px;');

    var elev = Reflect.field(data, "elevation");
    for (k in Reflect.fields(elev))
      lines.push('  --elev-$k: ${Reflect.field(elev, k)};');

    var track = Reflect.field(data, "track");
    for (k in Reflect.fields(track))
      lines.push('  --track-$k: ${Reflect.field(track, k)};');

    // Verbatim groups: the value carries its own unit (or none, for weight),
    // so the range axes stay one token line each.
    for (g in ["stroke", "weight", "measure"]) {
      var obj: Dynamic = Reflect.field(data, g);
      for (k in Reflect.fields(obj))
        lines.push('  --$g-$k: ${Reflect.field(obj, k)};');
    }

    var motion = Reflect.field(data, "motion");
    for (k in Reflect.fields(motion))
      lines.push('  --motion-$k: ${Reflect.field(motion, k)};');

    lines.push('  --focus-ring: ${Reflect.field(data, "focus-ring")};');

    var hl = Reflect.field(data, "hairline");
    lines.push('  --hairline-w: ${Reflect.field(hl, "w")}px;');

    var semantic = Reflect.field(data, "semantic");
    for (k in Reflect.fields(semantic))
      lines.push('  --semantic-$k: var(--${Reflect.field(semantic, k)});');

    var wb = Reflect.field(data, "workbench");
    for (k in ["toolbar", "panel-title-row", "row", "ctl", "stage-min", "status-bar", "popover", "preview", "gutter"])
      lines.push('  --wb-$k: ${Reflect.field(wb, k)}px;');

    for (b in ["side-dock", "slot"]) {
      var o = Reflect.field(wb, b);
      lines.push('  --wb-$b: ${Reflect.field(o, "default")}px;');
      lines.push('  --wb-$b-max: ${Reflect.field(o, "max")}px;');
      lines.push('  --wb-$b-min: ${Reflect.field(o, "min")}px;');
    }

    var rail = Reflect.field(wb, "rail");
    lines.push('  --wb-rail: ${Reflect.field(rail, "default")}px;');
    lines.push('  --wb-rail-icon-only: ${Reflect.field(rail, "icon-only")}px;');

    var margin = Reflect.field(wb, "margin");
    lines.push('  --wb-margin-page: ${Reflect.field(margin, "page")}px;');
    lines.push('  --wb-margin-panel: ${Reflect.field(margin, "panel")}px;');

    var page = Reflect.field(wb, "page");
    for (p in ["design", "logic", "motion"]) {
      var po = Reflect.field(page, p);
      lines.push('  --wb-page-$p-toolbar: ${Reflect.field(po, "toolbar")}px;');
      lines.push('  --wb-page-$p-panel1: ${Reflect.field(po, "panel1")}px;');
      lines.push('  --wb-page-$p-panel2: ${Reflect.field(po, "panel2")}px;');
    }

    var frame = Reflect.field(wb, "frame");
    for (f in ["phone", "tablet", "desktop"]) {
      var fo = Reflect.field(frame, f);
      lines.push('  --wb-frame-$f-w: ${Reflect.field(fo, "w")}px;');
      lines.push('  --wb-frame-$f-h: ${Reflect.field(fo, "h")}px;');
    }

    var bezel = Reflect.field(wb, "bezel");
    lines.push('  --wb-bezel-band: ${Reflect.field(bezel, "band")}px;');
    for (f in ["phone", "tablet", "desktop"]) {
      var bo = Reflect.field(bezel, f);
      lines.push('  --wb-bezel-$f-radius: ${Reflect.field(bo, "radius")}px;');
      lines.push('  --wb-bezel-$f-color: ${Reflect.field(bo, "color")};');
    }

    var timeline = Reflect.field(wb, "timeline");
    lines.push('  --wb-timeline-min: ${Reflect.field(timeline, "min")}px;');
    lines.push('  --wb-timeline-max: ${Reflect.field(timeline, "max")}px;');

    lines.sort(Reflect.compare);

    // Retina draws the true hairline; 1x rounds up to a device pixel.
    return ":root {\n" + lines.join("\n") + "\n}\n"
      + '@media (min-resolution: 2dppx) {\n  :root { --hairline-w: ${Reflect.field(hl, "retina")}px; }\n}\n';
  }
}
