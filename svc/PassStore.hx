package svc;

import kernel.canonical.*;
import svc.Store;

// PassStore — the provisioned-pass index, the store-level record of who has
// paid. One file at the store root (passes.json), written only through here, so
// a pass is never half-written and never drifted from the file that names it.
//
// A pass is the object a payment produces: a stable id, a bearer token the
// client sends as `Authorization: Bearer <token>`, the plan it unlocks, and the
// wall-clock instant it was provisioned (ints/strings only — no float). The
// paid tier (boundary().paid) is gated behind a valid pass by Valoricd.handle;
// a request bearing no valid pass is refused 403 with the boundary in the body,
// so a client can read what it must buy.
//
// The token is the credential. It is not derived from the email, so revoking or
// rotating a pass does not rename the buyer, and a leaked token is not an
// email leak. Passes.json is a canonical JsonValue array, byte-stable across
// runs by construction (Canonical.serialize sorts keys), the same law Store's
// ledgers live under.

class PassStore {
  // The pass index path for a store root. One file, not a directory: the set of
  // passes is small and read whole on every gate check, the way Store.head reads
  // a whole HEAD.
  public static function path(root: String): String {
    return root + "/passes.json";
  }

  // The whole index, or an empty array if the store has never provisioned one.
  // A corrupt file is a refused load, surfaced to the caller, not silently
  // emptied — an empty index when a pass exists would hide a paying buyer.
  public static function load(root: String): Array<Pass> {
    var p = path(root);
    if (!sys.FileSystem.exists(p)) return [];
    var raw = try Canonical.parse(sys.io.File.getContent(p)) catch (e: Dynamic)
      throw 'passes.json: unreadable: $e';
    return switch raw.kind {
      case JArray: [for (e in raw.aval) Pass.of(e)];
      case _: throw 'passes.json: expected an array, got ${raw.kind}';
    }
  }

  public static function passByToken(root: String, token: String): Null<Pass> {
    for (pass in load(root)) if (pass.token == token) return pass;
    return null;
  }

  // Upsert by id, then rewrite the whole file the way Store.fork rewrites a
  // genesis — one construction, so the file is a function of the resulting set.
  public static function savePass(root: String, pass: Pass): Void {
    var all = load(root);
    var found = false;
    for (i in 0...all.length) {
      if (all[i].id == pass.id) { all[i] = pass; found = true; break; }
    }
    if (!found) all.push(pass);
    var p = path(root);
    var d = p.substr(0, p.lastIndexOf("/"));
    if (!sys.FileSystem.exists(d)) sys.FileSystem.createDirectory(d);
    var buf = new StringBuf();
    buf.add(Canonical.serialize(JsonValue.arrayV([for (pp in all) pp.toJson()])));
    buf.add("\n");
    sys.io.File.saveContent(p, buf.toString());
  }
}
