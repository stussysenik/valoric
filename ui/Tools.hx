package ui;

enum Tool {
  TSelect;
  TRect;
  TEllipse;
  TText;
  TFrame;
  TPen;
}

@:structInit class ToolState {
  public var tool: Tool;
  public var drawing: Bool;
  public var startX: Int;
  public var startY: Int;
  public var curX: Int;
  public var curY: Int;
}

class Tools {
  public static function name(t: Tool): String {
    return switch t {
      case TSelect: "Select";
      case TRect: "Rectangle";
      case TEllipse: "Ellipse";
      case TText: "Text";
      case TFrame: "Frame";
      case TPen: "Pen";
    }
  }

  public static function key(t: Tool): String {
    return switch t {
      case TSelect: "v";
      case TRect: "r";
      case TEllipse: "o";
      case TText: "t";
      case TFrame: "f";
      case TPen: "p";
    }
  }

  public static function fromKey(k: String): Null<Tool> {
    return switch k.toLowerCase() {
      case "v": TSelect;
      case "r": TRect;
      case "o": TEllipse;
      case "t": TText;
      case "f": TFrame;
      case "p": TPen;
      case _: null;
    }
  }

  public static final ALL: Array<Tool> = [TSelect, TRect, TEllipse, TText, TFrame, TPen];

  public static function init(): ToolState {
    return {tool: TSelect, drawing: false, startX: 0, startY: 0, curX: 0, curY: 0};
  }

  public static function begin(ts: ToolState, x: Int, y: Int): ToolState {
    return {tool: ts.tool, drawing: true, startX: x, startY: y, curX: x, curY: y};
  }

  public static function move(ts: ToolState, x: Int, y: Int): ToolState {
    return {tool: ts.tool, drawing: ts.drawing, startX: ts.startX, startY: ts.startY, curX: x, curY: y};
  }

  public static function end(ts: ToolState): ToolState {
    return {tool: ts.tool, drawing: false, startX: 0, startY: 0, curX: 0, curY: 0};
  }

  public static function rect(ts: ToolState): {x: Int, y: Int, w: Int, h: Int} {
    var x = ts.startX < ts.curX ? ts.startX : ts.curX;
    var y = ts.startY < ts.curY ? ts.startY : ts.curY;
    var w = ts.startX < ts.curX ? ts.curX - ts.startX : ts.startX - ts.curX;
    var h = ts.startY < ts.curY ? ts.curY - ts.startY : ts.startY - ts.curY;
    return {x: x, y: y, w: w, h: h};
  }
}
