package kernel.canonical;

class JsonInt extends JsonValue {
  public var n: Int;
  public function new(n: Int) { super(JInt); this.n = n; }
}
