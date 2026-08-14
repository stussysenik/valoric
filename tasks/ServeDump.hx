package tasks;
import kernel.canonical.*;
import haxe.io.Bytes;
import sync.Valoricd;
class ServeDump {
  static function main() {
    var store = "./store";
    var c = "bf9fbdd69afb0c383b70af158e58de1277b97dd939f0c9aa24fdb1ae71d3de34";
    var tokens = sys.io.File.getContent("ds/tokens.json");
    var res = Valoricd.handle(store, tokens, "GET", '/c/$c', new Map<String, String>(), Bytes.alloc(0));
    Sys.print(res.body.toString());
  }
}
