package svc;

import haxe.io.Bytes;
import kernel.canonical.*;
import kernel.events.Events;
import kernel.ledger.Ledger;
import svc.Http.Res;
import svc.Store.Proj;
import svc.Wire;

// valoric — the sync client. Two commands over the endpoints valoricd serves:
// `push` sends what the server lacks and moves the serving head, `clone`
// writes a server's creation into a fresh local store.
//
// The protocol is pure over ledger records and the transport is an argument, so
// both halves are provable without a port — the same handle/main split the
// server uses. `net` is the only socket in the module; a test passes a call
// that reaches Valoricd.handle directly and exercises the identical bytes.
//
// A printed URL is a claim about a machine. `push` prints one only after the
// ack states the head is stored, and a refusal is raised rather than written
// into a local file that no server could serve.
// (method, target, body) -> response body; non-200 is thrown by whatever owns
// the connection, so the protocol below never reads a status. Auth is bound at
// the transport (`net`), not here: the paid tier gates on a bearer pass, and the
// socket layer is the one place that can read the credential from the buyer's
// environment and write the header — so the protocol below never carries a token.
typedef Call = (method: String, target: String, body: String) -> String;

class Client {
  // Offer the local leaves, send exactly the versions the server's own leaf set
  // does not reach, then name the head. The need-set is computed here and not
  // read from the ack: the server states which offered leaves it lacks, while
  // what must travel is every version between its frontier and ours.
  public static function push(store: String, c: String, call: Call): Array<String> {
    var led = Store.dir(store, c);
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    if (versions.length == 0) throw 'creation $c: not in $store';
    var head = Ledger.loadHead(led + "/HEAD");
    if (head == "") throw 'creation $c: no local HEAD — nothing to serve';
    var mine = Store.leaves(versions);

    var ack = OfferAck.of(Canonical.parse(call("POST", "/v0/offer", Wire.ser(new Offer(c, mine)))), "");
    var want = Store.need(mine, ack.have, versions);
    var evs = Events.load(led + "/events.jsonl").events;
    var sent = SendAck.of(Canonical.parse(call("POST", "/v0/send",
      Wire.ser(new Send(c, head, Store.packs(want, versions, evs))))), "");
    if (sent.refused.length > 0)
      throw 'push refused: ' + [for (r in sent.refused) '${r.h}: ${r.reason}'].join("; ");
    return sent.stored;
  }

  // Empty offer for the head, empty-have pull for everything, then the same
  // verified append the server performs on arrival — so a clone re-hashes every
  // op and version it receives instead of trusting the bytes it was handed.
  public static function clone(store: String, c: String, call: Call): String {
    var ack = OfferAck.of(Canonical.parse(call("POST", "/v0/offer", Wire.ser(new Offer(c, [])))), "");
    var packs = unpack(call("GET", '/v0/pull/$c?have=', ""));
    if (packs.length == 0) throw 'creation $c: the server sent no packs';
    var got = Store.append(store, c, packs);
    if (got.refused.length > 0)
      throw 'clone refused: ' + [for (r in got.refused) '${r.h}: ${r.reason}'].join("; ");
    if (ack.head != null) Store.setHead(store, c, ack.head);
    return Store.dir(store, c);
  }

  // The pull body is one canonical pack per line. A blank line is the trailing
  // newline of the last pack, never an empty record.
  public static function unpack(body: String): Array<Pack> {
    var out: Array<Pack> = [];
    for (i => line in body.split("\n")) if (line != "") out.push(Pack.of(Canonical.parse(line), 'packs[$i]'));
    return out;
  }

  // The index, over the same seam. The protocol returns the records; the CLI
  // shell below does the printing, so this is provable without capturing
  // stdout. An empty store is a valid store, not an error.
  public static function list(call: Call): Array<Proj> {
    return Proj.list(Canonical.parse(call("GET", "/v0/projects", "")), "");
  }

  public static function url(host: String, port: Int, c: String): String {
    return 'http://$host:$port/c/$c';
  }

  // The socket transport. One connection per call, closed by the peer's
  // Connection: close, which is the only framing the server writes.
  public static function net(host: String, port: Int): Call {
    var token = Sys.getEnv("VALORIC_TOKEN");
    var heads = token == null ? null : ["Authorization: Bearer " + token];
    return function(method: String, target: String, body: String): String {
      var s = new sys.net.Socket();
      var res: Res;
      try {
        s.connect(new sys.net.Host(host), port);
        s.output.write(Http.ask(method, target, '$host:$port', method == "GET" ? null : Bytes.ofString(body), heads));
        s.output.flush();
        res = Http.res(s.input);
      } catch (e: Dynamic) {
        try s.close() catch (_: Dynamic) {}
        throw '$method $target: $e';
      }
      try s.close() catch (_: Dynamic) {}
      if (res.code != 200) throw '$method $target: ${res.code} ${res.body.toString()}';
      return res.body.toString();
    };
  }

  static function main() {
    var a = Sys.args();
    var cmd = a.length > 0 ? a[0] : "";
    var store = "./store";
    var c = "";
    var to = Valoricd.LOOPBACK + ":" + Valoricd.PORT;
    for (i in 0...a.length) {
      if (a[i] == "--store" && i + 1 < a.length) store = a[i + 1];
      if (a[i] == "--c" && i + 1 < a.length) c = a[i + 1];
      if ((a[i] == "--to" || a[i] == "--from") && i + 1 < a.length) to = a[i + 1];
    }
    if ((cmd != "push" && cmd != "clone" && cmd != "list") || (cmd != "list" && c == "")) {
      Sys.println("valoric push|clone --c <creation> --store <dir> [--to host:port]");
      Sys.println("valoric list [--to host:port]");
      Sys.exit(2);
    }
    var k = to.lastIndexOf(":");
    var host = k < 0 ? to : to.substr(0, k);
    var port = k < 0 ? Valoricd.PORT : Std.parseInt(to.substr(k + 1));
    var call = net(host, port);
    try {
      if (cmd == "push") { push(store, c, call); Sys.println(url(host, port, c)); }
      else if (cmd == "list") for (p in list(call)) Sys.println('${p.c} ${p.head} ${p.n}');
      else Sys.println(clone(store, c, call));
    } catch (e: Dynamic) {
      Sys.println(Std.string(e));
      Sys.exit(1);
    }
  }
}
