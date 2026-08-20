package components;

import component.Component;
import store.BuilderStore;

class Inspector extends Component {
  var builder:BuilderStore;

  public function new(builder:BuilderStore) {
    this.builder = builder;
  }

  #if js
  override function render():String {
    var p = builder.state().params;

    return '
      <div class="w-60 bg-white ba-l b--black-10 overflow-y-auto pa3">
        <h2 class="f5 fw6 mb3">Properties</h2>

        <label class="db mb1 fw6 f6">Business name</label>
        <input class="input-reset ba b--black-20 pa2 mb3 w-100 f6" type="text" id="inName" value="${p.businessName}">

        <label class="db mb1 fw6 f6">Type</label>
        <select class="input-reset ba b--black-20 pa2 mb3 w-100 f6" id="inType">
          <option value="restaurant" ${p.businessType == "restaurant" ? "selected" : ""}>Restaurant</option>
          <option value="shop" ${p.businessType == "shop" ? "selected" : ""}>Shop</option>
          <option value="portfolio" ${p.businessType == "portfolio" ? "selected" : ""}>Portfolio</option>
        </select>

        <label class="db mb1 fw6 f6">Vibe</label>
        <select class="input-reset ba b--black-20 pa2 mb3 w-100 f6" id="inVibe">
          <option value="modern" ${p.vibe == "modern" ? "selected" : ""}>Modern</option>
          <option value="classic" ${p.vibe == "classic" ? "selected" : ""}>Classic</option>
          <option value="bold" ${p.vibe == "bold" ? "selected" : ""}>Bold</option>
        </select>

        <label class="db mb1 fw6 f6">Primary color</label>
        <input class="input-reset ba b--black-20 pa2 mb3 w-100" type="color" id="inColor" value="${p.primaryColor}">

        <label class="db mb1 fw6 f6">Pages</label>
        <div class="mb3">
          <label class="db f6"><input type="checkbox" id="pgHome" checked> Home</label>
          <label class="db f6"><input type="checkbox" id="pgMenu" checked> Menu</label>
          <label class="db f6"><input type="checkbox" id="pgContact" checked> Contact</label>
        </div>

        <button class="f6 link dim br2 ph3 pv2 mb2 dib white bg-dark-green w-100" id="genBtn">Regenerate</button>
      </div>';
  }

  override function bind():Void {
    on("#inName", "input", (e) -> {
      builder.setParam("businessName", cast(e.target, js.html.InputElement).value);
    });
    on("#inType", "change", (e) -> {
      builder.setParam("businessType", cast(e.target, js.html.SelectElement).value);
    });
    on("#inVibe", "change", (e) -> {
      builder.setParam("vibe", cast(e.target, js.html.SelectElement).value);
    });
    on("#inColor", "input", (e) -> {
      builder.setParam("primaryColor", cast(e.target, js.html.InputElement).value);
    });
    on("#genBtn", "click", (_) -> {
      #if js
      js.Browser.alert("Regenerating with new params...");
      #end
    });
  }
  #end
}
