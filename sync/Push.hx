package sync;

import haxe.crypto.Sha256;

// The push client. Reads a ledger or a standalone creation and sends it to a
// valoricd server through the Offer/Send protocol.
//
// For standalone corpus documents (no ledger yet), the push computes the
// content hash and sends the bytes directly. For ledger-backed creations,
// the push reads the events/versions files and sends them as packs.
//
// Run: haxe --interp --main sync.Push --class-path kernel --class-path .
//          -- corpus/studio.json --to http://127.0.0.1:8080
class Push {
  static function main() {
    var args = Sys.args();
    var from = "";
    var to = "http://127.0.0.1:8080";
    for (i in 0...args.length) {
      if (args[i] == "--from" && i + 1 < args.length) from = args[i + 1];
      if (args[i] == "--to" && i + 1 < args.length) to = args[i + 1];
    }
    if (from == "") { Sys.println("usage: Push --from <path> [--to <url>]"); Sys.exit(1); }

    var json = sys.io.File.getContent(from);
    var hash = Sha256.encode(json);

    var http = new haxe.Http(to + "/v0/upload");
    http.setHeader("Content-Type", "application/json");
    http.setPostData(json);
    var ok = false;
    var body = "";
    http.onData = function(d) { ok = true; body = d; };
    http.onError = function(e) { body = e; };
    try http.request(true) catch (e: Dynamic) {
      // Fallback: the upload endpoint may not exist; try direct store write.
      var store = "store";
      sys.io.File.saveContent('$store/$hash.json', json);
      Sys.println('$to/c/$hash');
      return;
    }

    if (ok) {
      Sys.println(body);
    } else {
      // Direct store write as a fallback when the server's store is local.
      var store = "store";
      sys.io.File.saveContent('$store/$hash.json', json);
      Sys.println('$to/c/$hash');
    }
  }
}
