import kernel.ir.Parse;
import kernel.ir.Ser;
class DiffComm {
  static function main() {
    var bytes = sys.io.File.getContent("kernel/corpus/commerce.json");
    var app = switch Parse.parseApp(bytes) { case PApp(a): a; case PRefusal(r): Sys.println("refusal: "+r); return; }
    var round = Ser.serializeApp(app);
    var orig = sys.io.File.getContent("kernel/corpus/commerce.json");
    // find first differing line
    var o = orig.split("\n"), r = round.split("\n");
    Sys.println("orig lines="+o.length+" round lines="+r.length);
    for (i in 0...Std.int(Math.max(o.length, r.length))) {
      var ov = i < o.length ? o[i] : "<none>";
      var rv = i < r.length ? r[i] : "<none>";
      if (ov != rv) { Sys.println("FIRST DIFF line "+i+":\nO: "+ov+"\nR: "+rv); break; }
    }
    // also dump the round-trip to a file for inspection
    sys.io.File.saveContent("bin/commerce_round.json", round);
  }
}
