package components;

import component.Component;
import store.BuilderStore;

class Canvas extends Component {
  var builder:BuilderStore;

  public function new(builder:BuilderStore) {
    this.builder = builder;
  }

  #if js
  override function render():String {
    var p = builder.state().params;
    var name = p.businessName == "" ? "Your Business" : p.businessName;
    var color = p.primaryColor;

    return '
      <div class="flex-1 overflow-y-auto pa4 bg-light-gray">
        <div class="mw6 center ba b--black-10 bg-white shadow-4">
          <div class="pa3 bb b--black-10 flex justify-between items-center">
            <span class="f6 fw6">${name}</span>
            <span class="f6 gray">Home</span>
          </div>
          <div class="pa4" style="background:${color};color:white;">
            <h1 class="f1 fw6 ma0 mb2">${name}</h1>
            <p class="f4 ma0 opacity-80">Welcome to ${name}. Best in town.</p>
          </div>
          <div class="pa3">
            <h2 class="f4 fw6 mb2">Menu</h2>
            <div class="mb2 bb b--black-10 pb2">
              <div class="flex justify-between"><span>Burger</span><span class="gray">$12</span></div>
            </div>
            <div class="mb2 bb b--black-10 pb2">
              <div class="flex justify-between"><span>Salad</span><span class="gray">$9</span></div>
            </div>
            <div class="mb2">
              <div class="flex justify-between"><span>Steak</span><span class="gray">$24</span></div>
            </div>
          </div>
          <div class="pa3 bt b--black-10">
            <h2 class="f4 fw6 mb2">Contact</h2>
            <p class="f6 gray ma0">123 Main St · (555) 123-4567</p>
          </div>
          <div class="pa2 bt b--black-10 tc">
            <span class="f7 gray">Built with Valoric</span>
          </div>
        </div>
      </div>';
  }
  #end
}
