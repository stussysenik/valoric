package verify;

import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;

class Overlay {
  public static function paint(canvas: CanvasElement, ir: Dynamic,
      report: Verify.Report): Void {
    #if dev
    var ctx = canvas.getContext2d();
    ctx.strokeStyle = "#ef4444";
    ctx.lineWidth = 2;
    ctx.font = "12px monospace";
    ctx.fillStyle = "#ef4444";

    var nodes: Array<Dynamic> = try {
      Reflect.field(ir, "nodes");
    } catch (_) [];
    if (nodes == null) return;

    for (node in nodes) {
      var id = Reflect.field(node, "id");
      var layout = Reflect.field(node, "layout");
      var bounds = layout != null ? Reflect.field(layout, "bounds") : null;
      if (bounds != null) {
        var x = Reflect.field(bounds, "x");
        var y = Reflect.field(bounds, "y");
        var w = Reflect.field(bounds, "w");
        var h = Reflect.field(bounds, "h");
        if (x != null && y != null && w != null && h != null) {
          ctx.strokeRect(x, y, w, h);
          ctx.fillText(id, x, y - 4);
        }
      }
    }
    #end
  }
}
