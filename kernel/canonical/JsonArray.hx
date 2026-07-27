package kernel.canonical;

class JsonArray extends JsonValue {
  public var items: Array<JsonValue>;
  public function new(?items: Array<JsonValue>) {
    super(JArray);
    this.items = items != null ? items : [];
  }
}
