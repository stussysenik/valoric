package svc;

import kernel.canonical.*;
import svc.Wire;

// One provisioned pass. Flat, canonical-serializable, no nested records — the
// same shape the wire records use, so one parser reads both. Lives in its own
// file because a .hx exports only its filename-matched top-level type, so a
// `Pass` declared in PassStore.hx is module-private by Haxe's file rule.
class Pass {
  public var id: String;
  public var token: String;
  public var email: String;
  public var plan: String;
  public var created: Int;

  public function new(id: String, token: String, email: String, plan: String, created: Int) {
    this.id = id; this.token = token; this.email = email; this.plan = plan; this.created = created;
  }

  public function toJson(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", JsonValue.stringV(id));
    m.set("token", JsonValue.stringV(token));
    m.set("email", JsonValue.stringV(email));
    m.set("plan", JsonValue.stringV(plan));
    m.set("created", JsonValue.intV(created));
    return JsonValue.objectV(m);
  }

  public static function of(j: JsonValue): Pass {
    var m = Wire.obj(j, "pass", ["id", "token", "email", "plan", "created"], []);
    return new Pass(
      Wire.str(m.get("id"), "pass.id"),
      Wire.str(m.get("token"), "pass.token"),
      Wire.str(m.get("email"), "pass.email"),
      Wire.str(m.get("plan"), "pass.plan"),
      Wire.num(m.get("created"), "pass.created"));
  }
}
