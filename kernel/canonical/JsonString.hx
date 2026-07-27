package kernel.canonical;

class JsonString extends JsonValue {
  public var s: String;
  public function new(s: String) { super(JString); this.s = s; }
}
