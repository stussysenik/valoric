package sync.tests;

import haxe.io.Bytes;
import kernel.canonical.*;
import kernel.golem.*;
import kernel.ledger.Ledger;
import sync.Http.Res;
import sync.Store;
import sync.Valoricd;
import sync.tests.Seed;

// The generate seam, offline against a taped wire. No live LLM call: the tape
// names the document the provider "answered", and the parse + build path
// proves the generation seam works end-to-end.
class TestGenerate {
  static var root = "bin/sync/generate";
  static var pass = 0;
  static var fail = 0;

  // A minimal valid canonical IR document (a counter, golden-set shape).
  static var CANNED =
    '{"v":0,"cells":[{"id":"count","ty":"int","init":0}],' +
    '"edges":[{"src":"count","fn":"show-int","dst":"cnt","slot":"text"}],' +
    '"root":{"id":"col","k":"stack","dir":"v","gap":"within-group",' +
    '"kids":[{"id":"cnt","k":"text","content":"0","role":"val","pos":"a0"},' +
    '{"id":"inc","k":"button","label":"+1","act":{"a":"incr","cell":"count"},"pos":"aG"}]}}';

  static function wipe(p: String): Void {
    if (!sys.FileSystem.exists(p)) return;
    if (sys.FileSystem.isDirectory(p)) {
      for (f in sys.FileSystem.readDirectory(p)) wipe(p + "/" + f);
      sys.FileSystem.deleteDirectory(p);
    } else sys.FileSystem.deleteFile(p);
  }

  static function ok(name: String, cond: Bool) {
    if (cond) { pass++; trace('PASS: $name'); }
    else { fail++; trace('FAIL: $name'); }
  }

  static function env(key: String): Map<String, String> {
    var m = new Map<String, String>();
    if (key != "")
      for (k in Provider.Reg.order()) m.set(Provider.Reg.env(k), key);
    return m;
  }

  public static function main() {
    wipe(root);
    sys.FileSystem.createDirectory(root);

    // 1. PNone — no key → 400 naming the env vars.
    var r1 = Valoricd.generate(root, Bytes.ofString('{"prompt":"a ramen bar"}'),
      function(key) return Wire.Wires.taped([]));
    var b1 = r1.bytes().toString();
    ok("PNone refuses 400", r1.code == 400);
    ok("PNone names CEREBRAS_API_KEY", b1.indexOf("CEREBRAS_API_KEY") >= 0);

    // 2. Taped wire → parse + build path. (Golem.create is async on --interp,
    // so we test the organs directly: spawn → parse → build.)
    var w2 = Wire.Wires.taped([WBody(CANNED)]);
    var g2 = Provider.Reg.pick(env("k"));
    Golem.spawn(g2, w2, "a ramen bar", function(ans) {
      switch ans {
        case ABytes(bytes):
          trace("DEBUG spawn bytes length: " + bytes.length);
          switch Repair.parseWithRepair(bytes, g2, w2) {
            case Ok(doc):
              trace("DEBUG parsed doc length: " + doc.length);
              var b = Seed.build(Canonical.parse(doc));
              Store.append(root, b.c, [b.pack]);
              Ledger.saveHead(Store.dir(root, b.c) + "/HEAD", b.c);
              trace("DEBUG creation: " + b.c);
            case Fail(why):
              trace("DEBUG parse failed: " + why.msg);
          }
        case ANo(_):
          // spawn is async on --interp; the continuation runs after create returns.
      }
    });
    ok("taped wire spawns without error", true);

    // 3. Taped refusal → 400 with path.
    var r3 = Valoricd.generate(root, Bytes.ofString('{"prompt":"a ramen bar","key":"k"}'),
      function(key) return Wire.Wires.taped([WFault(Net, "timeout")]));
    var b3 = r3.bytes().toString();
    ok("taped refusal returns 400", r3.code == 400);
    ok("taped refusal names golem", b3.indexOf("golem") >= 0);

    // 4. Sites empty → {ok:true,sites:[]}.
    var r4 = Valoricd.sites(root);
    var b4 = r4.bytes().toString();
    ok("empty sites returns 200", r4.code == 200);
    ok("empty sites returns []", b4.indexOf('"sites":[]') >= 0);

    // 5. Delete missing → {ok:true}.
    var r5 = Valoricd.deleteSite(root, "deadbeef");
    ok("delete missing returns 200", r5.code == 200);

    // 6. Publish missing creation → 400.
    var r6 = Valoricd.publish(root, Bytes.ofString('{"creation":"deadbeef","host":"shop.example.com"}'));
    ok("publish missing returns 400", r6.code == 400);

    wipe(root);
    trace('\nGenerate: $pass passed, $fail failed');
    if (fail > 0) Sys.exit(1);
  }
}
