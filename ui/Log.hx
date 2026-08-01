package ui;

import kernel.canonical.*;
import kernel.events.*;

// The corpus. A version says what the document became; this says what was
// done to it — the keystrokes that never reached a commit, the press that
// opened a gesture, and the refusals, none of which a version can hold. What
// the grammar pinched on is only readable here, so a refusal is data rather
// than a sentence that scrolled past.
//
// Held in memory: kernel.events.Events writes a file, and the browser has no
// hand for one. The array is exposed whole rather than behind a writer of its
// own, so the surface that persists it later takes it as it stands.
class Log {
  // Coalescing groups acts by a 12ms window, so a run of typing that cannot
  // say when each keystroke landed cannot be read back as one op. The shell
  // binds the wall clock; a test binds a counter it controls.
  public static var clock: Void->Int = function() return 0;

  static var es: Array<Event> = [];
  static var n = 0;

  // One act, recorded. `p` names what the act touched — the ledger path for a
  // commit, the field for a keystroke — and is what coalescing groups by;
  // `was`/`now` are the value on either side of it, which is what a group of
  // keystrokes becomes one patch from.
  //
  // `w` is the hand behind the act and defaults to the person, because every
  // act this surface records is a person's until a proposal is accepted. It is
  // last and optional so no existing call site restates the common case, and
  // Ops.coalesce already closes an op on a writer change — so a golem-authored
  // step cannot be folded into a run of human keystrokes.
  public static function emit(k: EventKind, p: String, ?was: String,
      ?now: String, ?w: Writer): Event {
    var m = new Map<String, JsonValue>();
    m.set("p", JsonValue.stringV(p));
    if (was != null) m.set("f", JsonValue.stringV(was));
    if (now != null) m.set("t", JsonValue.stringV(now));
    var e = new Event(n, clock(), w == null ? Human : w, k, JsonValue.objectV(m));
    n++;
    es.push(e);
    return e;
  }

  public static function all(): Array<Event> {
    return es;
  }

  // Every act since the given index, which is how a check reads one gesture
  // out of a session rather than the whole run.
  public static function since(i: Int): Array<Event> {
    return es.slice(i);
  }

  public static function count(): Int {
    return es.length;
  }

  // The acts are read back as the ops they imply by Ops.coalesce, which is
  // the kernel's law and is called there: no collection of ops is held or
  // returned here, so the ledger stays the only place ops live.
  public static function wipe(): Void {
    es = [];
    n = 0;
  }
}
