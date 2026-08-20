package component;

class Component {
  #if js
  var el:js.html.Element;
  var unsubs:Array<Void -> Void> = [];
  #end

  #if js
  public function mount(parent:js.html.Element):Void {
    el = cast js.Browser.document.createElement("div");
    parent.appendChild(el);
    refresh();
    bind();
  }

  function refresh():Void {
    el.innerHTML = render();
  }

  function bind():Void {}
  #end

  function render():String return "";

  #if js
  public function watch<T>(store:store.Store<T>, fn:T -> Void):Void {
    unsubs.push(store.subscribe(fn));
  }

  public function on(sel:String, event:String, handler:Dynamic -> Void):Void {
    #if js
    var target = el.querySelector(sel);
    if (target != null) target.addEventListener(event, handler);
    #end
  }
  #end

  public function destroy():Void {
    #if js
    for (unsub in unsubs) unsub();
    if (el != null && el.parentNode != null) el.parentNode.removeChild(el);
    #end
  }
}
