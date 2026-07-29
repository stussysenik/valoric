package kernel.ledger;

import kernel.canonical.*;
import kernel.ops.Ops;

class Snapshot {
  public var rev: Int;
  public var state: JsonValue;

  public function new(rev: Int, state: JsonValue) {
    this.rev = rev;
    this.state = state;
  }

  public function toString(): String {
    return 'Snapshot(rev=$rev)';
  }
}

class Version {
  public var v: String;
  public var parents: Array<String>;
  public var ops: Array<String>;

  public function new(v: String, parents: Array<String>, ops: Array<String>) {
    this.v = v;
    this.parents = parents;
    this.ops = ops;
  }

  public function toJson(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("v", new JsonString(v));
    m.set("parents", new JsonArray([for (p in parents) new JsonString(p)]));
    m.set("ops", new JsonArray([for (o in ops) new JsonString(o)]));
    return new JsonObject(m);
  }

  public function toString(): String {
    return Canonical.serialize(toJson());
  }

  public static function fromJson(v: JsonValue): Version {
    var obj: JsonObject = cast v;
    var ver = (cast obj.map.get("v"): JsonString).s;
    var parentArr: JsonArray = cast obj.map.get("parents");
    var opsArr: JsonArray = cast obj.map.get("ops");
    var parents = [for (p in parentArr.items) (cast p: JsonString).s];
    var ops = [for (o in opsArr.items) (cast o: JsonString).s];
    return new Version(ver, parents, ops);
  }
}

class Ledger {
  public static function fold(genesis: JsonValue, ops: Array<kernel.ops.Op>): Snapshot {
    var state = genesis;
    for (op in ops) {
      state = kernel.ops.Ops.applyOp(state, op);
    }
    return new Snapshot(ops.length, state);
  }

  public static function state(genesis: JsonValue, versions: Array<Version>, allOps: Array<kernel.ops.Op>, head: String): Snapshot {
    var vMap = new Map<String, Version>();
    for (v in versions) vMap.set(v.v, v);

    var opMap = new Map<String, kernel.ops.Op>();
    for (o in allOps) opMap.set(o.id, o);

    var chain: Array<String> = [];
    var current = head;
    while (current != null && current != "") {
      chain.unshift(current);
      var version = vMap.get(current);
      if (version == null) break;
      if (version.parents.length > 0) {
        current = version.parents[0];
      } else {
        current = "";
      }
    }

    var opsInOrder: Array<kernel.ops.Op> = [];
    for (vid in chain) {
      var version = vMap.get(vid);
      if (version != null) {
        for (opId in version.ops) {
          var op = opMap.get(opId);
          if (op != null) opsInOrder.push(op);
        }
      }
    }

    return fold(genesis, opsInOrder);
  }

  // A version is named by its own hash: its canonical bytes with `v` emptied.
  // Parents carry their own hashes, so the name covers every version reachable
  // from it (LEDGER-FORMAT.md, Hash Recipe).
  public static function vhash(v: Version): String {
    return haxe.crypto.Sha256.encode(Canonical.serialize(new Version("", v.parents, v.ops).toJson()));
  }

  // Genesis has no parent, so an empty head is an empty parents list — the one
  // root a creation id can be derived from. The name is derived, never chosen.
  public static function commit(head: String, ops: Array<kernel.ops.Op>): {version: Version, head: String} {
    var v = new Version("", head == null || head == "" ? [] : [head], [for (o in ops) o.id]);
    v.v = vhash(v);
    return {version: v, head: v.v};
  }

  #if !js
  public static function loadVersions(path: String): Array<Version> {
    if (!sys.FileSystem.exists(path)) return [];
    var content = sys.io.File.getContent(path);
    var lines = content.split("\n");
    var versions: Array<Version> = [];
    for (line in lines) {
      if (line == "" || isWhitespace(line)) continue;
      try {
        var v = Canonical.parse(line);
        versions.push(Version.fromJson(v));
      } catch (ex: String) {
        break;
      }
    }
    return versions;
  }

  public static function saveVersion(path: String, v: Version): Void {
    var content = v.toString() + "\n";
    var f = sys.io.File.append(path, false);
    f.writeString(content);
    f.close();
  }

  public static function loadHead(path: String): String {
    if (!sys.FileSystem.exists(path)) return "";
    var content = sys.io.File.getContent(path);
    return StringTools.trim(content);
  }

  public static function saveHead(path: String, hash: String): Void {
    sys.io.File.saveContent(path, hash);
  }
  #end

  static function isWhitespace(s: String): Bool {
    for (i in 0...s.length) {
      var c = StringTools.fastCodeAt(s, i);
      if (c != ' '.code && c != '\t'.code && c != '\r'.code) return false;
    }
    return true;
  }
}
