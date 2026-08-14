// MCP server for Valoric — the bus over which tools attach straight in (D140).
//
// One language (Haxe -> js), one artifact, owns stdio natively. The kernel is
// reached as a pure function (Parse + Eval + Registry), never by reaching past
// the bus. Speaks Model Context Protocol: JSON-RPC 2.0, Content-Length framed
// over stdio, request id echoed so a client can correlate.
//
//   haxe -cp kernel -cp bus --main bus.Mcp --js bin/mcp.js -D no-compilation
//   node bin/mcp.js        # then pipe MCP requests on stdin
//
// Tools are one registry row each — name, description, inputSchema, handler —
// the same single-entry law the canvas commands obey (D45/D111). A new tool is
// a row here, never a second implementation.

import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.ir.Ir.Parsed;
import kernel.ir.Ir.Gate;
typedef Target = kernel.emit.Target;

class Mcp {
  // Registry is a module of static functions, not a class — bind the one we need.
  static var Registry_registry:()->Array<Target> = kernel.emit.Registry.registry;

  // ---- Node API via js.Syntax (no externs, no npm deps) -------------------
  static function write(s:String) js.Syntax.code("process.stdout.write({0})", s);
  static function byteLen(s:String):Int return js.Syntax.code("Buffer.byteLength({0},'utf8')", s);

  // ---- Message loop -------------------------------------------------------
  // Flowing utf8 mode: Node delivers a 'data' string per chunk. We keep one
  // buffer and pull every complete Content-Length-framed message out of it
  // before returning. No paused mode, no read(n) size dance — chunk boundaries
  // don't matter because we only consume whole frames.
  static var buf = "";
  static var LEN = new EReg("Content-Length:\\s*(\\d+)", "i");

  static function loop() {
    js.Syntax.code("process.stdin.setEncoding('utf8')");
    js.Syntax.code("process.stdin.resume()");
    js.Syntax.code("process.stdin.on('data',function(s){Mcp.buf+=s.toString();Mcp.drain()})");
  }

  static function drain() {
    while (true) {
      var hdrEnd = buf.indexOf("\r\n\r\n");
      if (hdrEnd < 0) return;
      var hdr = buf.substr(0, hdrEnd);
      if (!LEN.match(hdr)) { buf = buf.substr(hdrEnd + 4); continue; }
      var len = Std.parseInt(LEN.matched(1));
      var bodyStart = hdrEnd + 4;
      if (buf.length < bodyStart + len) return;   // body not complete yet — wait for more
      var body = buf.substr(bodyStart, len);
      buf = buf.substr(bodyStart + len);
      handle(body);
    }
  }

  static function frame(msg:String):String return "Content-Length: " + byteLen(msg) + "\r\n\r\n" + msg;

  // ---- JSON-RPC dispatch ---------------------------------------------------
  static function handle(body:String) {
    var req = try haxe.Json.parse(body) catch (_) null;
    if (req == null) return;               // spec: no response to a non-object
    var id = Reflect.field(req, "id");
    var method = Std.string(Reflect.field(req, "method"));
    var params = Reflect.field(req, "params");
    var res = switch (method) {
      case "initialize": onInit(id, params);
      case "tools/list": onToolsList(id);
      case "tools/call": onCall(id, params);
      case _: jsonRpcErr(id, -32601, "method not found: " + method);
    }
    if (res != null) write(frame(res));
  }

  static function onInit(id:Dynamic, params:Dynamic):String {
    var caps = { tools: { listChanged: false } };
    var info = { name: "valoric", title: "Valoric", version: "0.1.0" };
    return resp(id, { protocolVersion: "2024-11-05", capabilities: caps, serverInfo: info });
  }

  static function onToolsList(id:Dynamic):String {
    var tools = [
      {
        name: "valoric_parse",
        description: "Parse a Valoric IR document (JSON text) to its canonical form. Returns the normalized IR, or a refusal naming the gate, path, and message.",
        inputSchema: { type: "object", properties: { text: { type: "string", description: "Raw IR document text." } }, required: ["text"] }
      },
      {
        name: "valoric_eval",
        description: "Evaluate a Valoric IR document to a runtime snapshot (cells, slots, kinds, order).",
        inputSchema: { type: "object", properties: { text: { type: "string", description: "Raw IR document text." } }, required: ["text"] }
      },
      {
        name: "valoric_targets",
        description: "List the compilation targets the IR reaches (the registry rows).",
        inputSchema: { type: "object", properties: {}, required: [] }
      }
    ];
    return resp(id, { tools: tools });
  }

  static function onCall(id:Dynamic, params:Dynamic):String {
    if (params == null) return jsonRpcErr(id, -32602, "missing params");
    var name = Std.string(Reflect.field(params, "name"));
    var args = Reflect.field(params, "arguments");
    var text = args == null ? "" : Std.string(Reflect.field(args, "text"));
    var out = switch (name) {
      case "valoric_parse": toolParse(text);
      case "valoric_eval": toolEval(text);
      case "valoric_targets": toolTargets();
      case _: return jsonRpcErr(id, -32601, "unknown tool: " + name);
    }
    return resp(id, { content: [{ type: "text", text: out }] });
  }

  // ---- Tools (the bus surface) --------------------------------------------
  static function gateStr(g:Gate):String return switch (g) { case G1Shape: "G1Shape"; case G2Graph: "G2Graph"; };

  static function toolParse(text:String):String {
    return switch (Parse.parseApp(text)) {
      case PApp(a): haxe.Json.stringify(Ser.appJson(a), null, "  ");
      case PRefusal(r): haxe.Json.stringify({ error: true, gate: gateStr(r.gate), path: r.path, msg: r.msg }, null, "  ");
    }
  }

  static function toolEval(text:String):String {
    return switch (Parse.parseApp(text)) {
      case PRefusal(r): haxe.Json.stringify({ error: true, gate: gateStr(r.gate), path: r.path, msg: r.msg }, null, "  ");
      case PApp(a):
        var rt = kernel.eval.Eval.init(a);
        var cellCount = 0; for (_ in rt.cells.keys()) cellCount++;
        var slotCount = 0; for (_ in rt.slots.keys()) slotCount++;
        var kindCount = 0; for (_ in rt.kinds.keys()) kindCount++;
        haxe.Json.stringify({
          cells: cellCount,
          slots: slotCount,
          order: rt.order.length,
          kinds: kindCount
        }, null, "  ");
    }
  }

  static function toolTargets():String {
    var ts = Registry_registry();
    var names = [for (t in ts) t.name()];
    return haxe.Json.stringify(names, null, "  ");
  }

  // ---- JSON-RPC helpers ----------------------------------------------------
  static function resp(id:Dynamic, result:Dynamic):String {
    return haxe.Json.stringify({ jsonrpc: "2.0", id: id, result: result });
  }
  static function jsonRpcErr(id:Dynamic, code:Int, msg:String):String {
    return haxe.Json.stringify({ jsonrpc: "2.0", id: id, error: { code: code, message: msg } });
  }

  static function main() {
    js.Syntax.code("process.stderr.write('[valoric-mcp] ready (stdio)\\n')");
    loop();
  }
}
