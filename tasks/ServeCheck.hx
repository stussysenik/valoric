package tasks;
import kernel.canonical.*;
import haxe.io.Bytes;
import sync.Http;
import sync.Valoricd;
class ServeCheck {
  static function main() {
    var store = "./store";
    var c = "bf9fbdd69afb0c383b70af158e58de1277b97dd939f0c9aa24fdb1ae71d3de34";
    var tokens = sys.io.File.getContent("ds/tokens.json");
    var res = Valoricd.handle(store, tokens, "GET", '/c/$c', new Map<String, String>(), Bytes.alloc(0));
    var body = res.body.toString();
    Sys.println('HTTP ${res.code}  bytes=${body.length}');
    Sys.println('has data-valoric-creation: ${body.indexOf("data-valoric-creation") >= 0}');
    Sys.println('has <img: ${body.indexOf("<img") >= 0}');
    Sys.println('has Add: ${body.indexOf("Add") >= 0}');
    Sys.println('has Cart: ${body.indexOf("Cart") >= 0}');
    Sys.println('has runtime bootstrap: ${body.indexOf("valoric") >= 0}');
  }
}
