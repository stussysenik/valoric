package svc.tests;

import svc.Pass;
import svc.PassStore;

// Entitle a store by writing one pass — the post-payment state the webhook
// produces. A public URL (/c/<c>) loads for anyone iff the store holds a pass,
// and a stranger with the link cannot send a bearer header, so entitlement is
// store-level, not per-request. The webhook's own verify -> provision seam is
// proved by the serve suite (TestServe); this runner is its stand-in in the
// gate, so the round-trip and steel-thread legs test the live (paid) projection
// against a store that holds a pass — not the 403 boundary an empty store serves.
//
// Run: haxe -cp kernel -cp . --main svc.tests.Provision --interp -- <store> <token> <email>
class Provision {
  static function main() {
    var a = Sys.args();
    if (a.length < 3) {
      Sys.println("provision <store> <token> <email>");
      Sys.exit(2);
    }
    var store = a[0], token = a[1], email = a[2];
    PassStore.savePass(store, new Pass("pass_" + token, token, email, "hosted-sync-and-serve", 0));
    if (PassStore.passByToken(store, token) == null)
      throw 'provision did not persist token $token';
    Sys.println("provisioned " + token);
  }
}
