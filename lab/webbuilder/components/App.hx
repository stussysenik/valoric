package components;

import component.Component;
import store.BuilderStore;
import components.Interview;
import components.Canvas;
import components.Inspector;
import verify.DomSurface;
import verify.Verify;

class App extends Component {
  var builder:BuilderStore;
  var interview:Interview;
  var canvas:Canvas;
  var inspector:Inspector;

  public function new(builder:BuilderStore) {
    this.builder = builder;
    interview = new Interview(builder);
    canvas = new Canvas(builder);
    inspector = new Inspector(builder);
  }

  #if js
  override function render():String {
    var step = builder.state().step;

    if (step == 0) return '
      <div class="h-100 flex flex-column">
        <header class="pa3 bb b--black-10 bg-white flex justify-between items-center">
          <span class="f5 fw6">Valoric Builder</span>
          <span class="f6 gray">Step 1 of 2</span>
        </header>
        <div class="flex-1 flex justify-center items-center bg-light-gray">
          <div class="w-90 mw6" data-mount="interview">
            ' + interview.render() + '
          </div>
        </div>
      </div>';

    if (step >= 1) return '
      <div class="h-100 flex flex-column">
        <header class="pa3 bb b--black-10 bg-white flex justify-between items-center">
          <span class="f5 fw6">Valoric Builder</span>
          <span class="f6 gray">Step 2 of 2 — Editing</span>
        </header>
        <div class="flex-1 flex">
          <div class="flex-1 flex" data-mount="canvas">
            ' + canvas.render() + '
          </div>
          <div data-mount="inspector">
            ' + inspector.render() + '
          </div>
        </div>
      </div>';

    return "";
  }

  override function refresh():Void {
    el.innerHTML = render();
    mountChild(interview, "interview");
    mountChild(canvas, "canvas");
    mountChild(inspector, "inspector");
    #if dev
    verify();
    #end
  }

  function verify():Void {
    var canvasEl = el.querySelector('[data-mount="canvas"]');
    if (canvasEl != null) {
      var surface = new DomSurface(canvasEl);
      var report = Verify.check(surface, expectedNodeCount());
      if (!report.passed)
        js.Browser.console.log('[verify-render] ' + report.errors.join("; "));
    }
  }

  function expectedNodeCount():Int {
    return 1;
  }

  override function bind():Void {
    watch(builder.store, (_) -> refresh());
  }

  function mountChild(child:Component, id:String):Void {
    var target = el.querySelector('[data-mount="' + id + '"]');
    if (target != null) {
      child.el = target;
      child.bind();
    }
  }
  #end
}
