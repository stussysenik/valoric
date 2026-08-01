package kernel.emit.targets;

import kernel.emit.Target.Built;
import kernel.ir.Ir;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// What every target whose script is JS and whose template is HTML answers the
// same way: identifiers, literal syntax, the statements an action runs, and the
// declaration block a node's paint becomes. A target passes the two seats that
// actually vary — how a cell is read, and how one is written — and holds its own
// framework syntax itself.
//
// The seats are the whole difference this file exists to isolate. React writes
// through a setter, Svelte assigns a rune, Vue assigns a field of one reactive
// record; every statement below is that difference applied and nothing more.
// React predates this pack and still holds its own copy — folding it needs no
// change here, only the two closures (NOTES, task 5).
class Web {
  final read: CellId -> String;
  final write: (CellId, String) -> String;

  public function new(read: CellId -> String, write: (CellId, String) -> String) {
    this.read = read;
    this.write = write;
  }

  // --- names ------------------------------------------------------------
  // A cell id is [a-z0-9-]; a JS identifier admits no hyphen, so a hyphen joins
  // the next word by capitalising it. The map is injective over that charset —
  // an id cannot carry an uppercase letter — so no two cells share a name.

  public static function ident(id: CellId): String {
    var parts = (id : String).split("-");
    var out = parts[0];
    for (i in 1...parts.length) out += up(parts[i]);
    return out;
  }

  public static function up(s: String): String {
    return s == "" ? "" : s.charAt(0).toUpperCase() + s.substr(1);
  }

  // A record field is written bare where JS admits it and subscripted where it
  // does not, so a field name outside the identifier charset still reads.
  static final BARE = ~/^[a-z][a-z0-9]*$/;

  public static function member(name: String): String {
    return BARE.match(name) ? '.$name' : '[${str(name)}]';
  }

  public static function key(name: String): String {
    return BARE.match(name) ? name : str(name);
  }

  // The name a repeater binds each row to. One word, because a nested repeater
  // has no wire spelling: the day a list of lists parses, the walk hands the
  // target a depth and this becomes a function of it.
  public static final ROW = "item";

  public static function field(name: String): String {
    return ROW + member(name);
  }

  // One escape for every string that reaches the output. JSON string syntax is a
  // subset of JS string syntax, so this is the whole rule.
  public static function str(s: String): String {
    return haxe.Json.stringify(s);
  }

  public static function lit(v: Val): String {
    return switch v {
      case VInt(i): Std.string(i);
      case VStr(s): str(s);
      case VBool(b): b ? "true" : "false";
      case VList(_, items): "[" + [for (i in items) lit(i)].join(", ") + "]";
      // A Map states no iteration order and the output must be byte-identical
      // across processes, so fields are written in sorted name order.
      case VRec(fields): {
        var names = [for (k in fields.keys()) k];
        names.sort(Reflect.compare);
        "{" + [for (n in names) '${key(n)}: ${lit(fields.get(n))}'].join(", ") + "}";
      }
    }
  }

  // --- paint ------------------------------------------------------------

  // Scale.cssOf is the one derivation — the served page reads the same string —
  // and an HTML template takes it as it stands. The values stay var() references
  // to the token sheet, so a creation wears its own tokens wherever it runs.
  public static function css(st: Style, ?lead: String): String {
    var own = Scale.cssOf(st);
    var all = lead == null || lead == "" ? own : (own == "" ? lead : '$lead;$own');
    // A measure is a column, and a column sits in its page: max-width alone
    // flushes it to the start. React.paint still holds its own copy; folding it
    // onto this pack is where the two become one (NOTES, task 5).
    switch st.measure {
      case Some(MeFull) | None:
      case Some(_): all = all == "" ? "margin-inline:auto" : '$all;margin-inline:auto';
    }
    return all;
  }

  // An attribute value is delimited by a double quote, so a double quote inside
  // it is the one character that has to move. Token references carry none; a
  // document's own string can.
  public static function attr(v: String): String {
    return StringTools.replace(v, '"', "&quot;");
  }

  // A template reads these as syntax, so a string carrying one is written as an
  // expression instead of as text. Plain text stays plain: the component reads
  // like one a person wrote, which is the point of emitting source.
  static final MARKUP = ~/[{}<>&]/;

  public static function markup(s: String): Bool {
    return MARKUP.match(s);
  }

  // Two spaces per level, every line of the fragment. Emitted source is read by
  // whoever owns the project, so it is indented the way they would indent it.
  public static function pad(s: String, n: Int): String {
    var lead = "";
    for (_ in 0...n) lead += "  ";
    return [for (line in s.split("\n")) line == "" ? "" : lead + line].join("\n");
  }

  // --- actions ----------------------------------------------------------

  public function set(cell: CellId, to: Val): String {
    return write(cell, lit(to));
  }

  public function incr(cell: CellId): String {
    return write(cell, '${read(cell)} + 1');
  }

  public function toggle(p: Path): String {
    return at(p, function(cur) return '!$cur');
  }

  public function patch(p: Path, to: Val): String {
    return at(p, function(_) return lit(to));
  }

  // One write to the path's root cell, rebuilt down to the step it addresses.
  function at(p: Path, next: String -> String): String {
    return write(p.root, put(read(p.root), p.steps, 0, next));
  }

  // Each step rebuilds the container it addresses and shares the rest. A key
  // step is a lookup by identity, never by position, so an address survives a
  // reorder — the property Step is shaped around.
  //
  // A row step names the item the press came from, so it is the key step with
  // the key read off the handler's row argument — Ir.bindRow's substitution,
  // resolved at press time instead of at emit time.
  static function put(cur: String, steps: Array<Step>, i: Int, next: String -> String): String {
    if (i >= steps.length) return next(cur);
    return switch steps[i] {
      case PField(n): '{...$cur, ${key(n)}: ${put(cur + member(n), steps, i + 1, next)}}';
      case PKey(k): row(cur, str(k), steps, i, next);
      case PRow: row(cur, ROW + ".key", steps, i, next);
    }
  }

  static function row(cur: String, k: String, steps: Array<Step>, i: Int,
                      next: String -> String): String {
    return '$cur.map((r) => (r.key === $k ? ${put("r", steps, i + 1, next)} : r))';
  }

  public function append(list: CellId, seq: CellId, fields: Array<Built>,
                         resets: Array<Built>): String {
    var rec = [for (f in fields) '${key(f.name)}: ${f.from}'].join(", ");
    var out = [
      write(list, '[...${read(list)}, {$rec}]'),
      write(seq, '${read(seq)} + 1')
    ];
    for (r in resets) out.push(write(r.name, r.from));
    return out.join("\n");
  }

  public function drop(list: CellId, key: String): String {
    return write(list, '${read(list)}.filter((r) => r.key !== $key)');
  }

  // A move is a remove and an insert. Both lists are named at emit time, so the
  // same-list case is a branch here and not a test in the emitted code; a key
  // that names no row leaves both lists as they were, which is Eval's answer.
  public function move(from: CellId, to: CellId, k: String, before: Null<String>): String {
    var key = str(k);
    var src = read(from);
    var out = [
      'const moving = $src.find((r) => r.key === $key);',
      'const kept = $src.filter((r) => r.key !== $key);'
    ];
    if (from == to) {
      out.push(write(to, 'moving === undefined ? kept : ${insert("kept", before)}'));
    } else {
      out.push(write(from, "kept"));
      var dst = read(to);
      out.push(write(to, 'moving === undefined ? $dst : ${insert(dst, before)}'));
    }
    return out.join("\n");
  }

  static function insert(into: String, before: Null<String>): String {
    return before == null
      ? '[...$into, moving]'
      : '$into.flatMap((r) => (r.key === ${str(before)} ? [moving, r] : [r]))';
  }
}
