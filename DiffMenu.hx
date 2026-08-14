import kernel.ir.Parse; import kernel.ir.Ser;
class DiffMenu {
  static function main() {
    var bytes = sys.io.File.getContent("kernel/corpus/menu.json");
    var app = switch Parse.parseApp(bytes) { case PApp(a): a; case PRefusal(r): Sys.println("refusal"); return; }
    var round = Ser.serializeApp(app);
    var o = bytes.split("\n"), r = round.split("\n");
    for (i in 0...Std.int(Math.max(o.length, r.length))) {
      var ov = i < o.length ? o[i] : "<none>";
      var rv = i < r.length ? r[i] : "<none>";
      if (ov != rv) { Sys.println("DIFF line "+i); Sys.println("O: "+ov.substr(0,200)); Sys.println("R: "+rv.substr(0,200)); return; }
    }
    Sys.println("IDENTICAL");
  }
}
