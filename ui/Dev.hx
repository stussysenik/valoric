package ui;

#if js
import js.Browser;
import js.html.Element;
#end
import kernel.canonical.*;
import kernel.events.Event;
import kernel.events.Writer;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import ui.Hist;

// The ledger read back. `state = fold(ledger)` is already the law and already
// proven in TestHist; nothing here is a second source. Three readings of the
// one ledger: the acts in the order they landed, the versions and their
// parents, and the state a version names — folded from genesis every time it
// is asked, so what the panel shows is the claim itself and never a copy of it.
//
// Distance is the ops on the walk between two versions: down to the version
// both ancestries share, undoing each version's ops, then up applying each
// version's ops. It is a number, not a rendering. TestDev proves the metric
// laws over a forked history and, the one that carries the meaning, that
// walking that many ops from one version lands byte-identically on the fold
// the other version names.
//
// The panel renders and navigates. It writes no op, so every act stays on the
// command registry and the ledger has one author.
class Dev {
  // Enough hash to name a version on a 24px row and still be unique in a
  // session; the full id is what every function here takes and returns.
  static final SHORT = 7;

  static final MAX = 32;

  // --- the DAG -------------------------------------------------------------

  // "" is genesis: the one id that names no version and is still a place the
  // walk can stand.
  public static function known(h: Hist, v: String): Bool {
    return v == "" || version(h, v) != null;
  }

  // Genesis-to-`v` ancestry, oldest first. An id the ledger does not hold has
  // no ancestry to speak of, which is a refusal rather than an empty history.
  public static function chain(h: Hist, v: String): Array<String> {
    var out: Array<String> = [];
    var cur = v;
    while (cur != null && cur != "") {
      out.unshift(cur);
      var ver = version(h, cur);
      if (ver == null) return [];
      cur = ver.parents.length > 0 ? ver.parents[0] : "";
    }
    return out;
  }

  public static function depth(h: Hist, v: String): Int {
    return chain(h, v).length;
  }

  // The deepest version both ancestries carry; "" when only genesis does.
  public static function meet(h: Hist, a: String, b: String): String {
    var ca = chain(h, a);
    var cb = chain(h, b);
    var i = 0;
    var out = "";
    while (i < ca.length && i < cb.length && ca[i] == cb[i]) {
      out = ca[i];
      i++;
    }
    return out;
  }

  // The walk from `a` to `b`: the versions whose ops come off, nearest first,
  // then the versions whose ops go on, oldest first. Two lists rather than one
  // signed list, because the two legs are applied by different functions.
  public static function path(h: Hist, a: String, b: String): {down: Array<String>, up: Array<String>} {
    var m = meet(h, a, b);
    var ca = chain(h, a);
    var cb = chain(h, b);
    var down = ca.slice(cut(ca, m));
    down.reverse();
    return {down: down, up: cb.slice(cut(cb, m))};
  }

  // The distance: how many ops that walk is. `-1` when either end is not in
  // the ledger — an unknown version is unreachable, never zero away.
  public static function dist(h: Hist, a: String, b: String): Int {
    if (!known(h, a) || !known(h, b)) return -1;
    var p = path(h, a, b);
    var n = 0;
    for (v in p.down) n += count(h, v);
    for (v in p.up) n += count(h, v);
    return n;
  }

  // --- state ---------------------------------------------------------------

  // The state a version names, folded from genesis on every ask. Never a
  // cache: this is the claim the panel exists to make visible.
  public static function at(h: Hist, v: String): Null<JsonValue> {
    if (!known(h, v)) return null;
    return Ledger.state(h.genesis, h.versions, h.ops, v).state;
  }

  // The same state reached the other way: from `a`'s fold, apply the ops the
  // walk names. That these two agree is what makes the distance a measure of
  // the document rather than of the graph drawn beside it. Within a version
  // the inverses come off in reverse order, so a version carrying more than
  // one op undoes as it was written.
  public static function walk(h: Hist, a: String, b: String): Null<JsonValue> {
    if (!known(h, a) || !known(h, b)) return null;
    var s = at(h, a);
    var p = path(h, a, b);
    for (v in p.down) {
      var ver = version(h, v);
      if (ver == null) return null;
      var k = ver.ops.length;
      while (k > 0) {
        k--;
        var o = op(h, ver.ops[k]);
        if (o == null) return null;
        s = Ops.applyOp(s, Ops.invert(o));
      }
    }
    for (v in p.up) {
      var ver = version(h, v);
      if (ver == null) return null;
      for (id in ver.ops) {
        var o = op(h, id);
        if (o == null) return null;
        s = Ops.applyOp(s, o);
      }
    }
    return s;
  }

  // --- renderings ----------------------------------------------------------

  public static function short(id: String): String {
    return id == "" ? "root" : id.substr(0, SHORT);
  }

  // The corpus rendered: what was done, in order. A refusal is the one act no
  // version can hold, so it is readable here and nowhere else — its own row,
  // carrying the kernel's own text, rather than a sentence that scrolled past.
  public static function acts(): Array<{i: String, w: String, k: String, p: String}> {
    var out: Array<{i: String, w: String, k: String, p: String}> = [];
    for (e in Log.all()) {
      var note = text(e, "f");
      out.push({
        i: Std.string(e.i),
        w: Event.writerName(e.w),
        k: Event.kindName(e.k),
        p: clip(note != "" ? note : text(e, "p"))
      });
    }
    return out;
  }

  // Every version the ledger holds: its name, its parent, the act it carries,
  // how far it stands from the head, and whether it is the head or the branch
  // tip an undo walked away from.
  public static function dag(h: Hist): Array<{v: String, par: String, n: String, d: String, at: String}> {
    var out: Array<{v: String, par: String, n: String, d: String, at: String}> = [];
    for (ver in h.versions) {
      var o = ver.ops.length > 0 ? op(h, ver.ops[0]) : null;
      out.push({
        v: short(ver.v),
        par: short(ver.parents.length > 0 ? ver.parents[0] : ""),
        n: clip(o == null ? Std.string(ver.ops.length) : o.name),
        d: Std.string(dist(h, ver.v, h.head)),
        at: ver.v == h.head ? "head" : (ver.v == h.tip ? "tip" : "")
      });
    }
    return out;
  }

  // The state a version names, as the values it holds. The document's own
  // bytes are one field of the fold and are not a row: a row is a value a
  // person reads, and the serialized document is a file.
  public static function cells(h: Hist, v: String): Array<{k: String, v: String}> {
    var s = at(h, v);
    var out: Array<{k: String, v: String}> = [];
    if (s == null || s.kind != JObject) return out;
    var c = s.oval.get("cells");
    if (c == null || c.kind != JObject) return out;
    var keys = [for (k in c.oval.keys()) k];
    keys.sort(Canonical.compareUtf8);
    for (k in keys) out.push({k: clip(k), v: clip(Canonical.serialize(c.oval.get(k)))});
    return out;
  }

  static function clip(s: String): String {
    return s.length <= MAX ? s : s.substr(0, MAX - 1) + "…";
  }

  static function text(e: Event, key: String): String {
    if (e.p == null || e.p.kind != JObject) return "";
    var v = e.p.oval.get(key);
    return (v != null && v.kind == JString) ? v.sval : "";
  }

  static function cut(c: Array<String>, m: String): Int {
    return m == "" ? 0 : c.indexOf(m) + 1;
  }

  static function count(h: Hist, id: String): Int {
    var v = version(h, id);
    return v == null ? 0 : v.ops.length;
  }

  static function version(h: Hist, id: String): Null<Version> {
    for (v in h.versions) if (v.v == id) return v;
    return null;
  }

  static function op(h: Hist, id: String): Null<Op> {
    for (o in h.ops) if (o.id == id) return o;
    return null;
  }

  // --- the surface ---------------------------------------------------------

  #if js
  static var box: Element = null;
  static var pick = "";

  // The panel toggles from the one registry row that names it. It is built
  // from the blocks the palette and the panels already use, so it takes its
  // density, its row height and its achromatic surface from the same rules —
  // no geometry of its own, and no box outside its own slot moves.
  public static function toggle(host: Element, h: Hist): Void {
    if (box != null) { shut(); return; }
    if (host == null) return;
    box = Browser.document.createElement("div");
    box.className = "pal";
    box.onpointerdown = function(e) e.stopPropagation();
    host.appendChild(box);
    pick = h.head;
    draw(h);
  }

  public static function shut(): Void {
    if (box == null) return;
    box.remove();
    box = null;
  }

  public static function open(): Bool {
    return box != null;
  }

  // Selecting a version reads its state back. It is a read: no op is written,
  // so the panel navigates the ledger and never authors into it.
  static function draw(h: Hist): Void {
    if (box == null) return;
    box.innerHTML = "";
    var rows = Browser.document.createElement("div");
    rows.className = "rows";
    box.appendChild(rows);

    for (r in dag(h)) {
      var b: js.html.ButtonElement = cast Browser.document.createElement("button");
      b.className = "node";
      b.setAttribute("data-name", r.v);
      if (r.v == short(pick)) b.setAttribute("aria-current", "true");
      b.appendChild(span("", r.v));
      b.appendChild(span("v", r.par + " " + r.n + " " + r.d + " " + r.at));
      var id = full(h, r.v);
      b.onclick = function(_) { pick = id; draw(h); };
      rows.appendChild(b);
    }
    for (c in cells(h, pick)) {
      var p = Browser.document.createElement("div");
      p.className = "prop";
      p.appendChild(span("pk", c.k));
      p.appendChild(span("pv", c.v));
      rows.appendChild(p);
    }
    for (a in acts()) {
      var p = Browser.document.createElement("div");
      p.className = "prop";
      p.appendChild(span("pk", a.i + " " + a.w + " " + a.k));
      p.appendChild(span("pv", a.p));
      rows.appendChild(p);
    }
  }

  static function full(h: Hist, s: String): String {
    for (v in h.versions) if (short(v.v) == s) return v.v;
    return "";
  }

  static function span(cls: String, t: String): Element {
    var e = Browser.document.createElement("span");
    if (cls != "") e.className = cls;
    e.textContent = t;
    return e;
  }
  #end
}
