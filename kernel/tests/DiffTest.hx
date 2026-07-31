package tests;
import sys.io.File;
import kernel.ir.Parse;
import kernel.ir.Ser;

class DiffTest {
  static function main() {
    var bytes = File.getContent("kernel/corpus/board.json");
    var app = switch Parse.parseApp(bytes) { case PApp(a): a; case PRefusal(r): throw r.render(); }
    var out = Ser.serializeApp(app);
    Sys.println("input len: " + bytes.length);
    Sys.println("output len: " + out.length);
    Sys.println("input last 10: " + [for (i in Std.int(Math.max(0,bytes.length-10))...bytes.length) bytes.charCodeAt(i)]);
    Sys.println("output last 10: " + [for (i in Std.int(Math.max(0,out.length-10))...out.length) out.charCodeAt(i)]);
    // Check for trailing newline
    if (bytes.length == out.length + 1 && bytes.charCodeAt(bytes.length - 1) == 10) {
      Sys.println("TRAILING NEWLINE in input");
    }
  }
}
