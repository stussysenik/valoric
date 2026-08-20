package component;

import store.Store;

// Base component — lit pattern, re-derived in Haxe.
// A component owns a DOM element, subscribes to stores, and re-renders on change.
// No shadow DOM: this is a lightweight app, not a design system primitive.
#if js
import js.Browser;
import js.html.Element;
import js.html.Event;

class Component {
  var el:Element;
  var unsubs:Array<Void -> Void> = [];

  public function new(tag:String = "div", classes:String = "") {
    el = Browser.document.createElement(tag);
    if (classes != "") el.className = classes;
  }

  // Render the component's HTML. Override in subclasses.
  public function render():String {
    return "";
  }

  // Mount the component into a parent element.
  public function mount(parent:Element):Component {
    parent.appendChild(el);
    refresh();
    return this;
  }

  // Re-render and push to DOM. Called after store changes.
  public function refresh():Void {
    el.innerHTML = render();
    bind();
  }

  // Bind event listeners after render. Override in subclasses.
  public function bind():Void {}

  // Subscribe to a store and auto-refresh on change.
  public function watch<T>(store:Store<T>, fn:T -> Void):Void {
    var unsub = store.subscribe((val) -> {
      fn(val);
      refresh();
    });
    unsubs.push(unsub);
  }

  public function destroy():Void {
    for (unsub in unsubs) unsub();
    unsubs = [];
    if (el.parentNode != null) el.parentNode.removeChild(el);
  }

  public function getElement():Element return el;
}
#else
// Non-JS stub for typechecking under --interp
class Component {
  public function new(tag:String = "div", classes:String = "") {}
  public function render():String return "";
  public function mount(parent:Dynamic):Component { return this; }
  public function refresh():Void {}
  public function bind():Void {}
  public function watch<T>(store:Store<T>, fn:T -> Void):Void {}
  public function destroy():Void {}
}
#end
