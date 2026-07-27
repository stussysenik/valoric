package kernel.events;

import kernel.canonical.*;

class Events {
  public static function append(path: String, e: Event): Void {
    var content = e.toString() + "\n";
    var f = sys.io.File.append(path, false);
    f.writeString(content);
    f.close();
  }

  public static function load(path: String): {events: Array<Event>, skipped: Null<{from: Int, to: Int}>} {
    if (!sys.FileSystem.exists(path)) {
      return {events: [], skipped: null};
    }
    var content = sys.io.File.getContent(path);
    var lines = content.split("\n");
    var events: Array<Event> = [];
    var skipped: Null<{from: Int, to: Int}> = null;
    var byteOffset = 0;
    for (line in lines) {
      var lineLen = line.length + 1;
      if (line == "" || isWhitespace(line)) {
        byteOffset += lineLen;
        continue;
      }
      try {
        var v = Canonical.parse(line);
        events.push(fromJsonValue(v));
      } catch (ex: String) {
        if (skipped == null) {
          skipped = {from: byteOffset, to: content.length};
        }
        break;
      }
      byteOffset += lineLen;
    }
    return {events: events, skipped: skipped};
  }

  static function isWhitespace(s: String): Bool {
    for (i in 0...s.length) {
      var c = StringTools.fastCodeAt(s, i);
      if (c != ' '.code && c != '\t'.code) return false;
    }
    return true;
  }

  public static function fromJsonValue(v: JsonValue): Event {
    var obj: JsonObject = cast v;
    var i = (cast obj.map.get("i"): JsonInt).n;
    var t = (cast obj.map.get("t"): JsonInt).n;
    var w = Event.parseWriter((cast obj.map.get("w"): JsonString).s);
    var k = Event.parseKind((cast obj.map.get("k"): JsonString).s);
    var p = obj.map.get("p");
    return new Event(i, t, w, k, p);
  }
}
