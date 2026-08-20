package apps.rungNotion;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.eval.Eval;
import kernel.eval.Eval.Rt;
import kernel.ir.Ser;
import kernel.canonical.Canonical;
import kernel.canonical.JsonValue;
import kernel.canonical.JsonObject;
import kernel.canonical.JsonArray;

#if js
import js.Browser;
import js.html.Element;
import js.html.InputElement;
import js.html.KeyboardEvent;
#end

// The notion clone runtime. Renders a list of blocks from the `blocks` cell,
// each inline-editable. Keyboard: Enter adds a block, Backspace on empty deletes,
// Tab changes type, ArrowUp/Down move between blocks. State lives in the kernel's
// evaluator; every edit is a typed op over the IR.
class Notion {
  static var rt: Rt;
  static var root: Element;

  #if js
  public static function main() {
    js.Syntax.code("window.V = { init: apps.rungNotion.Notion.init, press: apps.rungNotion.Notion.press, edit: apps.rungNotion.Notion.edit }");
  }

  public static function init(docJson: String): Void {
    switch Parse.parseApp(docJson) {
      case PApp(app):
        rt = Eval.init(app);
        root = Browser.document.body;
        render();
      case PRefusal(r):
        root = Browser.document.body;
        root.innerHTML = '<p style="color:red">' + r.render() + '</p>';
    }
  }

  // Render all blocks from the blocks cell.
  static function render(): Void {
    if (rt == null || root == null) return;
    root.innerHTML = "";
    var title = Browser.document.createElement("h1");
    title.textContent = "Notion Clone";
    title.style.fontSize = "24px";
    title.style.marginBottom = "16px";
    root.appendChild(title);

    var list = switch rt.cells.get("blocks") {
      case VList(_, items): items;
      case _: [];
    };

    for (item in list) {
      var block = renderBlock(item);
      root.appendChild(block);
    }
  }

  static function renderBlock(item: Val): Element {
    var row = Browser.document.createElement("div");
    row.style.marginBottom = "4px";
    row.style.display = "flex";
    row.style.alignItems = "center";
    row.style.gap = "8px";

    var fields = switch item {
      case VRec(f): f;
      case _: new Map();
    };

    var id = switch fields.get("id") { case VStr(s): s; case _: ""; };
    var type = switch fields.get("type") { case VStr(s): s; case _: "text"; };
    var text = switch fields.get("text") { case VStr(s): s; case _: ""; };
    var done = switch fields.get("done") { case VStr(s): s == "true"; case _: false; };

    // Type indicator / toggle
    var marker = Browser.document.createElement("span");
    marker.style.width = "20px";
    marker.style.textAlign = "center";
    marker.style.cursor = "pointer";
    marker.textContent = switch type {
      case "heading": "H";
      case "todo": done ? "✓" : "○";
      case "bullet": "•";
      case _: "";
    };
    marker.onclick = function(_) {
      var nextType = switch type {
        case "text": "todo";
        case "todo": "bullet";
        case "bullet": "heading";
        case "heading": "text";
        case _: "text";
      };
      editBlockType(id, nextType);
    };
    row.appendChild(marker);

    // Editable text
    var input: InputElement = cast Browser.document.createElement("input");
    input.type = "text";
    input.value = text;
    input.style.flex = "1";
    input.style.border = "none";
    input.style.outline = "none";
    input.style.fontSize = switch type { case "heading": "18px"; case _: "14px"; };
    input.style.fontWeight = switch type { case "heading": "bold"; case _: "normal"; };
    input.style.textDecoration = switch type { case "todo": done ? "line-through" : "none"; case _: "none"; };
    input.style.background = "transparent";
    input.setAttribute("data-id", id);

    input.addEventListener("keydown", function(e: KeyboardEvent) {
      var idx = getBlockIndex(id);
      if (e.key == "Enter") {
        e.preventDefault();
        addBlock(idx + 1, "text", "");
      } else if (e.key == "Backspace" && input.value == "") {
        e.preventDefault();
        deleteBlock(idx);
      } else if (e.key == "ArrowUp" && idx > 0) {
        e.preventDefault();
        focusBlock(idx - 1);
      } else if (e.key == "ArrowDown") {
        e.preventDefault();
        focusBlock(idx + 1);
      } else if (e.key == "Tab") {
        e.preventDefault();
        cycleType(idx, id, type);
      }
    });

    input.addEventListener("input", function(_) {
      updateBlockText(id, input.value);
    });

    row.appendChild(input);
    return row;
  }

  static function getBlockIndex(id: String): Int {
    var list = switch rt.cells.get("blocks") {
      case VList(_, items): items;
      case _: [];
    };
    var i = 0;
    for (item in list) {
      var fields = switch item { case VRec(f): f; case _: new Map(); };
      var bid = switch fields.get("id") { case VStr(s): s; case _: ""; };
      if (bid == id) return i;
      i++;
    }
    return 0;
  }

  static function focusBlock(index: Int): Void {
    var inputs = root.querySelectorAll("input[type=text]");
    if (index >= 0 && index < inputs.length) {
      var inp: InputElement = cast inputs[index];
      inp.focus();
    }
  }

  // --- Operations over the kernel IR ---

  static function updateBlockText(id: String, text: String): Void {
    var list = switch rt.cells.get("blocks") {
      case VList(_, items): items;
      case _: return;
    };
    var newItems = [];
    for (item in list) {
      var fields = switch item { case VRec(f): f; case _: new Map(); };
      var bid = switch fields.get("id") { case VStr(s): s; case _: ""; };
      if (bid == id) {
        var m = new Map<String, Val>();
        for (k in fields.keys()) {
          if (k == "text") m.set(k, VStr(text));
          else m.set(k, fields.get(k));
        }
        newItems.push(VRec(m));
      } else {
        newItems.push(item);
      }
    }
    rt.cells.set("blocks", VList(TRec([for (f in ["id","type","text","level","done"]) {name: f, ty: TStr}]), newItems));
  }

  static function editBlockType(id: String, newType: String): Void {
    var list = switch rt.cells.get("blocks") {
      case VList(_, items): items;
      case _: return;
    };
    var newItems = [];
    for (item in list) {
      var fields = switch item { case VRec(f): f; case _: new Map(); };
      var bid = switch fields.get("id") { case VStr(s): s; case _: ""; };
      if (bid == id) {
        var m = new Map<String, Val>();
        for (k in fields.keys()) {
          if (k == "type") m.set(k, VStr(newType));
          else m.set(k, fields.get(k));
        }
        newItems.push(VRec(m));
      } else {
        newItems.push(item);
      }
    }
    rt.cells.set("blocks", VList(TRec([for (f in ["id","type","text","level","done"]) {name: f, ty: TStr}]), newItems));
    render();
  }

  static function addBlock(index: Int, type: String, text: String): Void {
    var list = switch rt.cells.get("blocks") {
      case VList(_, items): items;
      case _: return;
    };
    var m = new Map<String, Val>();
    m.set("id", VStr("b" + Date.now().getTime()));
    m.set("type", VStr(type));
    m.set("text", VStr(text));
    m.set("level", VStr("0"));
    m.set("done", VStr("false"));
    var newItems = list.copy();
    newItems.insert(index, VRec(m));
    rt.cells.set("blocks", VList(TRec([for (f in ["id","type","text","level","done"]) {name: f, ty: TStr}]), newItems));
    render();
    focusBlock(index);
  }

  static function deleteBlock(index: Int): Void {
    var list = switch rt.cells.get("blocks") {
      case VList(_, items): items;
      case _: return;
    };
    if (list.length <= 1) return;
    var newItems = list.copy();
    newItems.splice(index, 1);
    rt.cells.set("blocks", VList(TRec([for (f in ["id","type","text","level","done"]) {name: f, ty: TStr}]), newItems));
    render();
    focusBlock(index > 0 ? index - 1 : 0);
  }

  static function cycleType(index: Int, id: String, currentType: String): Void {
    var next = switch currentType {
      case "text": "heading";
      case "heading": "todo";
      case "todo": "bullet";
      case "bullet": "text";
      case _: "text";
    };
    editBlockType(id, next);
  }

  public static function press(id: String): Void {}
  public static function edit(id: String, text: String): Void {}
  #end
}
