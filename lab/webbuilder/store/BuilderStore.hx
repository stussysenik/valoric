package store;

typedef SiteParams = {
  businessName:String,
  businessType:String,
  vibe:String,
  primaryColor:String,
  pages:Array<String>
}

typedef BuilderState = {
  step:Int,
  params:SiteParams,
  selectedNode:Null<String>
}

class BuilderStore {
  public var store:Store<BuilderState>;

  public function new() {
    store = new Store<BuilderState>({
      step: 0,
      params: {
        businessName: "",
        businessType: "restaurant",
        vibe: "modern",
        primaryColor: "#10b981",
        pages: ["home", "menu", "contact"]
      },
      selectedNode: null
    });
  }

  public function state():BuilderState return store.get();

  public function setParam(field:String, value:Dynamic):Void {
    store.update((s) -> {
      var params = Reflect.copy(s.params);
      Reflect.setField(params, field, value);
      return {step: s.step, params: params, selectedNode: s.selectedNode};
    });
  }

  public function nextStep():Void {
    store.update((s) -> {step: s.step + 1, params: s.params, selectedNode: s.selectedNode});
  }

  public function prevStep():Void {
    store.update((s) -> {step: s.step - 1, params: s.params, selectedNode: s.selectedNode});
  }

  public function selectNode(id:Null<String>):Void {
    store.update((s) -> {step: s.step, params: s.params, selectedNode: id});
  }

  public function subscribe(fn:BuilderState -> Void):Void -> Void {
    return store.subscribe(fn);
  }
}
