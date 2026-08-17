package verify;

#if js
import js.html.Element;
import verify.Surface.Bounds;

class DomSurface extends Surface {
  var root: Element;

  public function new(root: Element) {
    super();
    this.root = root;
  }

  override public function countNodes():Int {
    return countVisible(root);
  }

  override public function boundsAt(i:Int):Null<Bounds> {
    var els = visibleElements(root);
    if (i < 0 || i >= els.length) return null;
    return measure(els[i]);
  }

  override public function hasContentAt(b:Bounds):Bool {
    var els = visibleElements(root);
    for (el in els) {
      var m = measure(el);
      if (m.x >= b.x && m.y >= b.y &&
          m.x + m.w <= b.x + b.w &&
          m.y + m.h <= b.y + b.h)
        return true;
    }
    return false;
  }

  static function visibleElements(el: Element): Array<Element> {
    var result: Array<Element> = [];
    var children = el.children;
    for (i in 0...children.length) {
      var child = children[i];
      if (isVisible(child)) result.push(child);
    }
    return result;
  }

  static function countVisible(el: Element): Int {
    return visibleElements(el).length;
  }

  static function isVisible(el: Element): Bool {
    var rect = el.getBoundingClientRect();
    return rect.width > 0 && rect.height > 0;
  }

  static function measure(el: Element): Bounds {
    var rect = el.getBoundingClientRect();
    return {x: rect.x, y: rect.y, w: rect.width, h: rect.height};
  }
}
#else
class DomSurface extends Surface {
  public function new(root: Dynamic) {
    super();
  }
}
#end
