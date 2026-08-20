package components;

import component.Component;
import store.BuilderStore;

class Interview extends Component {
  var builder:BuilderStore;

  public function new(builder:BuilderStore) {
    this.builder = builder;
  }

  #if js
  override function render():String {
    var s = builder.state();
    var p = s.params;

    if (s.step == 0) return '
      <div class="pa4 mw6 center">
        <h1 class="f1 fw6 mb2">Build your site</h1>
        <p class="f4 gray mb4">Answer 3 questions. Get a live site in 30 seconds.</p>
        <label class="db mb2 fw6">Business name</label>
        <input class="input-reset ba b--black-20 pa2 mb4 w-100" type="text" id="bizName" value="${p.businessName}" placeholder="e.g. The Green Table">
        <label class="db mb2 fw6">Business type</label>
        <select class="input-reset ba b--black-20 pa2 mb4 w-100" id="bizType">
          <option value="restaurant" ${p.businessType == "restaurant" ? "selected" : ""}>Restaurant</option>
          <option value="shop" ${p.businessType == "shop" ? "selected" : ""}>Shop</option>
          <option value="portfolio" ${p.businessType == "portfolio" ? "selected" : ""}>Portfolio</option>
        </select>
        <label class="db mb2 fw6">Vibe</label>
        <select class="input-reset ba b--black-20 pa2 mb4 w-100" id="vibe">
          <option value="modern" ${p.vibe == "modern" ? "selected" : ""}>Modern</option>
          <option value="classic" ${p.vibe == "classic" ? "selected" : ""}>Classic</option>
          <option value="bold" ${p.vibe == "bold" ? "selected" : ""}>Bold</option>
        </select>
        <button class="f6 link dim br2 ph3 pv2 mb2 dib white bg-dark-green" id="nextBtn">Generate site</button>
      </div>';

    if (s.step == 1) return '
      <div class="pa4 mw6 center">
        <h1 class="f1 fw6 mb2">Your site is ready</h1>
        <p class="f4 gray mb4">Edit the canvas, tweak the inspector, publish when ready.</p>
        <div class="flex gap2">
          <button class="f6 link dim br2 ph3 pv2 mb2 dib white bg-dark-gray" id="backBtn">Back</button>
          <button class="f6 link dim br2 ph3 pv2 mb2 dib white bg-dark-green" id="publishBtn">Publish</button>
        </div>
      </div>';

    return "";
  }

  override function bind():Void {
    on("#bizName", "input", (e) -> {
      var el = cast(e.target, js.html.InputElement);
      builder.setParam("businessName", el.value);
    });
    on("#bizType", "change", (e) -> {
      var el = cast(e.target, js.html.SelectElement);
      builder.setParam("businessType", el.value);
    });
    on("#vibe", "change", (e) -> {
      var el = cast(e.target, js.html.SelectElement);
      builder.setParam("vibe", el.value);
    });
    on("#nextBtn", "click", (_) -> builder.nextStep());
    on("#backBtn", "click", (_) -> builder.prevStep());
    on("#publishBtn", "click", (_) -> {
      #if js
      js.Browser.alert("Stripe checkout would open here. $29/site.");
      #end
    });
  }
  #end
}
