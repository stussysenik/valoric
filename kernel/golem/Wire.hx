package kernel.golem;

// Every way the boundary can fail, closed. Junk covers a response that is not
// the shape the provider documents; Quota covers an exhausted allowance, which
// is a fault the caller must be able to tell apart from a bad answer.
enum Fault { Net; Time; Junk; Quota; }

enum Wired { WBody(body: String); WFault(f: Fault, msg: String); }

// The one place bytes cross the process boundary: a provider and a request
// body in, a response body or a fault out. Answering through a continuation
// rather than a return value is what lets the async driver reach a target with
// no blocking HTTP without the loop policy knowing which target it is on.
typedef Wire = Provider->String->(Wired->Void)->Void;

class Wires {
  public static function faultName(f: Fault): String {
    return switch f {
      case Net: "net";
      case Time: "timeout";
      case Junk: "malformed";
      case Quota: "quota";
    };
  }

  // A recorded transcript, consumed in order. Reading past the tape is a fault
  // rather than a wrap-around, so one unexpected extra provider call is visible
  // instead of being answered by a stale response.
  public static function taped(tape: Array<Wired>): Wire {
    var i = 0;
    return (g, body, back) -> back(i < tape.length ? tape[i++] : WFault(Net, "tape exhausted"));
  }

  // The live socket, one per target. Sys answers inside the call; js answers
  // later, which is the whole reason the wire takes a continuation. The key
  // lives in this closure and reaches nothing but the request header.
  //
  // The two targets classify a completed non-2xx differently and this is not an
  // oversight: haxe.Http reports a status error with no body, so sys can only
  // call it Net, while XHR delivers the body and `Golem.answer` reads the
  // provider's own error object out of it — an exhausted allowance is Quota on
  // js and Net on sys. Both refuse and neither yields bytes, so the seam's
  // contract holds on both; only the fault name in the refusal path differs.
  // Closing it needs a socket, so no offline leg can measure it.
  public static function live(key: String): Wire {
    return post(null, key);
  }

  // The page's wire. It carries no key: the daemon at `to` holds one and
  // relays the body verbatim in both directions, so a served byte never holds
  // a secret and this response is still the provider's own — one parser.
  public static function relay(to: String): Wire {
    return post(to, null);
  }

  static function post(to: Null<String>, key: Null<String>): Wire {
    return function(g: Provider, body: String, back: Wired->Void): Void {
      var url = to == null ? g.url : to;
      #if sys
      var out = new StringBuf();
      var got: Null<Wired> = null;
      var h = new haxe.Http(url);
      h.cnxTimeout = g.wait / 1000;
      h.addHeader("Content-Type", "application/json");
      if (key != null) h.addHeader("Authorization", "Bearer " + key);
      h.setPostData(body);
      h.onData = d -> { out.add(d); got = WBody(out.toString()); };
      h.onError = e -> { got = timedOut(e) ? WFault(Time, e) : WFault(Net, e); };
      h.onStatus = _ -> {};
      try h.request(true) catch (e: Dynamic) got = WFault(Net, Std.string(e));
      back(got == null ? WFault(Net, "no response") : got);
      #elseif js
      // One answer only: a request that times out after erroring would call back
      // twice, and the driver counts invocations to hold its bound.
      var x = new js.html.XMLHttpRequest();
      var said = false;
      var end = function(r: Wired): Void { if (!said) { said = true; back(r); } };
      x.open("POST", url, true);
      x.timeout = g.wait;
      x.setRequestHeader("Content-Type", "application/json");
      if (key != null) x.setRequestHeader("Authorization", "Bearer " + key);
      x.onload = _ -> end(WBody(x.responseText));
      x.onerror = _ -> end(WFault(Net, "the request did not reach the provider"));
      x.ontimeout = _ -> end(WFault(Time, "no answer inside " + g.wait + "ms"));
      x.send(body);
      #else
      back(WFault(Net, "no client on this target"));
      #end
    };
  }

  static function timedOut(e: String): Bool {
    var s = e.toLowerCase();
    return s.indexOf("timeout") >= 0 || s.indexOf("timed out") >= 0;
  }
}
