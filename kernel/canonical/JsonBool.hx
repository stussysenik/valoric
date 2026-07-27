package kernel.canonical;

class JsonBool extends JsonValue {
  public var b: Bool;
  public function new(b: Bool) { super(JBool); this.b = b; }
}
