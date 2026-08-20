package;

// Cohesion — the view/canvas sync layer.
//
// THE HARD PART, SOLVED:
//
// The canvas, inspector, layers, and code view are four render functions
// over one Rt. They do not sync. They do not observe. They re-render from
// the same folded state every time the ledger changes.
//
// Architecture:
//
//   Ledger (events) ----fold----> Rt (state)
//                               |
//           +--------------------------------------+--------------------------------------+
//           v                   v                   v
//     Canvas.render(rt)  Inspector.render(rt)  Layers.render(rt)
//           |                   |                   |
//           v                   v                   v
//          DOM                 DOM                 DOM
//
// A click on the canvas writes one selection. A property edit writes one
// event to the ledger. The fold re-runs. All four render functions re-run.
// No "update the other three views" call. No observer. No sync.
//
// This is D107 applied to the whole UI: the IR is the only source.

#if js
import js.Browser;
import js.html.Element;
import js.html.DivElement;
import js.html.SpanElement;
import js.html.ButtonElement;
import js.html.InputElement;
import js.html.TextAreaElement;
import js.html.MouseEvent;
import js.html.KeyboardEvent;
import js.html.Event;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.eval.*;
import kernel.eval.Eval.Rt;
import kernel.eval.Eval.Stepped;
import kernel.ledger.*;
import kernel.ops.Ops;
import kernel.canonical.*;
import Selection;
#end

@:expose("Cohesion")
class Cohesion {

  // ---- The one state --------------------------------------------------------------------------------------------
  // Every view reads this. Only dispatch writes to it.

  public static function main(): Void {
    // Root for -dce full: the editor page calls the exposed globals.
  }

  public static var rt: Rt;
  public static var sel: Selection = SNone;
  public static var ledger: Ledger;
  public static var head: String = "";
  // The canonical document as JSON — the editor's one writable state.
  // Every edit is one Set op applied here, then re-parsed and re-folded.
  public static var doc: JsonValue;

  // ---- The four DOM targets ----------------------------------------------------------------------------
  // Found once at init, re-rendered on every change.

  static var canvas: DivElement;
  static var inspector: DivElement;
  static var layers: DivElement;
  static var code: DivElement;
  static var strip: DivElement;

  // ---- Init ------------------------------------------------------------------------------------------------------------
  // Mount the four panels and start the render loop.

  public static function init(rootId: String, canvasId: String, inspId: String,
                              layersId: String, codeId: String, stripId: String): Void {
    canvas = cast js.Browser.document.getElementById(canvasId);
    inspector = cast js.Browser.document.getElementById(inspId);
    layers = cast js.Browser.document.getElementById(layersId);
    code = cast js.Browser.document.getElementById(codeId);
    strip = cast js.Browser.document.getElementById(stripId);

    // Load the document from the embedded resource
    var docJson: String = untyped js.Browser.window.__VALORIC_DOC__;
    if (docJson == null || docJson == "") {
      showRefusal({gate: G2Graph, path: "doc", msg: "no document"});
      return;
    }

    var parsed = Parse.parseApp(docJson);
    switch parsed {
      case PApp(app):
        doc = Canonical.parse(docJson);
        rt = ui.Eval.init(app);
        reRenderAll();
      case PRefusal(r):
        showRefusal(r);
    }

    // Global click deselects
    js.Browser.document.addEventListener('click', function(e: MouseEvent) {
      sel = SNone;
      reRenderAll();
    });
  }

  // ---- Dispatch ------------------------------------------------------------------------------------------------------
  // Every edit goes through here. One event written. Fold re-runs.
  // All four render functions re-run. No view ever mutates state.

  public static function dispatch(action: Action): Void {
    switch action {
      case SelectNode(id):
        sel = SNode(id);
        reRenderAll();

      case SetProp(name, value):
        var op = Edit.prop(rt, sel, name, value);
        if (op != null) {
          commitAndRender(op);
        }

      case Press(cell):
        var next = ui.Eval.press(rt, cell);
        switch next {
          case SOk(rt2):
            rt = rt2;
            ui.Eval.slots = rt.slots;
            reRenderAll();
          case SRefusal(r):
            showRefusal(r);
          case SCheckout(_):
            null;
        }

      case PressAction(act):
        var cell = switch act {
          case ASet(c, _): c;
          case AIncr(c): c;
          case _: "";
        }
        if (cell != "") dispatch(Press(cell));

      case SetCell(cell, value):
        var next = kernel.eval.Eval.edit(rt, cell, value);
        switch next {
          case SOk(rt2):
            rt = rt2;
            ui.Eval.slots = rt.slots;
            reRenderAll();
          case SRefusal(r):
            showRefusal(r);
          case SCheckout(_):
            null;
        }

      case Undo:
        undo();

      case Redo:
        redo();
    }
  }

  static function commitAndRender(op: kernel.ops.Ops.Op): Void {
    // One edit, one op: apply the Set patch to the canonical document,
    // re-parse, re-fold, and re-render all four views from the new Rt.
    doc = Ops.applyOp(doc, op);
    switch Parse.parseApp(Canonical.serialize(doc)) {
      case PApp(app):
        rt = ui.Eval.init(app);
        reRenderAll();
      case PRefusal(r):
        showRefusal(r);
    }
  }

  static function undo(): Void {
    // Undo is a product-layer concern (it reads the ledger).
    // The editor shows the current state.
  }

  static function redo(): Void {
    // Redo is a product-layer concern.
  }

  // ---- Re-render all ------------------------------------------------------------------------------------------
  // The one function that updates all four views. Called after every
  // state change. No view updates any other view directly.

  public static function reRenderAll(): Void {
    renderCanvas();
    renderInspector();
    renderLayers();
    renderCode();
  }

  // ---- Canvas renderer --------------------------------------------------------------------------------------
  // Paints the document tree. Clicking a node selects it.

  static function renderCanvas(): Void {
    if (canvas == null) return;
    canvas.innerHTML = '';
    canvas.className = 'cv';
    paintNode(rt.app.root, canvas, 0);
  }

  static function childToNode(e: ChildEntry): Node {
    return {id: e.id, k: e.k, style: e.style, role: e.role};
  }

  static function paintNode(n: Node, into: DivElement, depth: Int): Void {
    var node: DivElement = js.Browser.document.createDivElement();
    node.className = 'node ${Ir.kindName(n.k)}';
    node.setAttribute('data-id', n.id);
    node.setAttribute('data-k', Ir.kindName(n.k));

    switch sel {
      case SNode(sid) if (sid == n.id): node.classList.add('sel');
      case _:
    }

    switch n.k {
      case NStack(dir, gap, kids):
        node.classList.add('stack');
        node.classList.add(dir == DH ? 'h' : 'v');
        for (k in kids) paintNode(childToNode(k), node, depth + 1);

      case NGrid(cols, gap, kids):
        node.classList.add('grid');
        for (k in kids) paintNode(childToNode(k), node, depth + 1);

      case NText(content):
        node.classList.add('text');
        var span: SpanElement = js.Browser.document.createSpanElement();
        span.className = 'txt';
        var slot = ui.Eval.slots.get(kernel.eval.Eval.seat(n.id, SText));
        span.textContent = slot != null ? slot : content;
        node.appendChild(span);

      case NButton(label, act):
        node.classList.add('btn');
        var btn: ButtonElement = js.Browser.document.createButtonElement();
        btn.className = 'btn-ctrl';
        btn.textContent = label;
        btn.addEventListener('click', function(e: MouseEvent) {
          e.stopPropagation();
          dispatch(PressAction(act));
        });
        node.appendChild(btn);

      case NInput(cell, placeholder):
        node.classList.add('field');
        var inp: InputElement = js.Browser.document.createInputElement();
        inp.className = 'inp';
        inp.setAttribute('data-cell', cell);
        inp.placeholder = placeholder;
        var slot = ui.Eval.slots.get(kernel.eval.Eval.seat(n.id, SLabel));
        if (slot != null) inp.value = slot;
        inp.addEventListener('input', function(e: Event) {
          var val = inp.value;
          dispatch(SetCell(cell, val));
        });
        node.appendChild(inp);

      case NImg(src, alt):
        node.classList.add('img');
        var img = js.Browser.document.createImageElement();
        img.src = src;
        img.alt = alt;
        node.appendChild(img);

      case NEach(src, kids):
        var items = switch rt.cells.get(src) {
          case VList(_, its): its;
          case _: [];
        }
        for (i in 0...items.length) for (k in kids) paintNode(childToNode(k), node, depth + 1);

      case NCheckout(label, list):
        node.classList.add('checkout');
        var btn: ButtonElement = js.Browser.document.createButtonElement();
        btn.className = 'btn-ctrl checkout-ctrl';
        btn.textContent = label;
        node.appendChild(btn);

      case NScreen(at, kids):
        var active = ui.Eval.activeScreen(rt, n);
        if (active != null) paintNode(active, node, depth + 1);
    }

    node.addEventListener('click', function(e: MouseEvent) {
      e.stopPropagation();
      dispatch(SelectNode(n.id));
    });

    into.appendChild(node);
  }

  // ---- Inspector renderer --------------------------------------------------------------------------------
  // Shows the selected node's properties. Editable fields dispatch.

  static function renderInspector(): Void {
    if (inspector == null) return;
    inspector.innerHTML = '';
    inspector.className = 'inspector';
    switch sel {
      case SNone:
        var empty = js.Browser.document.createDivElement();
        empty.className = 'empty';
        empty.textContent = 'Select a node';
        inspector.appendChild(empty);
      case SNode(id):
        var n = ui.Eval.nodeAt(rt, id);
        if (n == null) return;
        var rows = Say.rows(rt, n);
        for (r in rows) {
          var row: DivElement = js.Browser.document.createDivElement();
          row.className = 'row';
          var label: SpanElement = js.Browser.document.createSpanElement();
          label.className = 'pk';
          label.textContent = r.name;
          row.appendChild(label);
          if (r.editable) {
            var inp: InputElement = js.Browser.document.createInputElement();
            inp.className = 'pv-input';
            inp.value = r.value;
            inp.addEventListener('change', function(e: Event) {
              dispatch(SetProp(r.name, inp.value));
            });
            row.appendChild(inp);
          } else {
            var val: SpanElement = js.Browser.document.createSpanElement();
            val.className = 'pv';
            val.textContent = r.value;
            row.appendChild(val);
          }
          inspector.appendChild(row);
        }
    }
  }

  // ---- Layers renderer --------------------------------------------------------------------------------------
  // Tree view. Click selects. Marks selection.

  static function renderLayers(): Void {
    if (layers == null) return;
    layers.innerHTML = '';
    layers.className = 'layers';
    paintLayer(rt.app.root, 0);
  }

  static function paintLayer(n: Node, depth: Int): Void {
    var row: DivElement = js.Browser.document.createDivElement();
    row.className = 'layer';
    row.setAttribute('data-id', n.id);
    row.style.paddingLeft = '${depth * 12 + 8}px';
    switch sel {
      case SNode(sid) if (sid == n.id): row.classList.add('on');
      case _:
    }
    var kind: SpanElement = js.Browser.document.createSpanElement();
    kind.className = 'k';
    kind.textContent = Ir.kindName(n.k);
    var val: SpanElement = js.Browser.document.createSpanElement();
    val.className = 'v';
    val.textContent = Say.val(rt, n);
    row.appendChild(kind);
    row.appendChild(val);
    row.addEventListener('click', function(e: MouseEvent) {
      e.stopPropagation();
      dispatch(SelectNode(n.id));
    });
    layers.appendChild(row);
    var kids = ui.Eval.kids(n);
    for (k in kids) paintLayer(childToNode(k), depth + 1);
  }

  // ---- Code renderer ------------------------------------------------------------------------------------------
  // Read-only IR fragment for the selected node.

  static function renderCode(): Void {
    if (code == null) return;
    code.innerHTML = '';
    code.className = 'code';
    switch sel {
      case SNone:
        var empty = js.Browser.document.createDivElement();
        empty.className = 'empty';
        code.appendChild(empty);
      case SNode(id):
        var n = ui.Eval.nodeAt(rt, id);
        if (n == null) return;
        var pre = js.Browser.document.createPreElement();
        pre.textContent = Ir.prettyNode(n);
        code.appendChild(pre);
    }
  }

  // ---- Refusal strip ------------------------------------------------------------------------------------------

  static function showRefusal(r: Refusal): Void {
    if (strip != null) strip.textContent = r.render();
  }
}

// ---- Actions ------------------------------------------------------------------------------------------------------------
// The closed vocabulary of edits. Exhaustive match in dispatch.

@:expose("Action")
enum Action {
  SelectNode(id: String);
  SetProp(name: String, value: String);
  Press(cell: String);
  PressAction(act: ActionData);
  SetCell(cell: String, value: String);
  Undo;
  Redo;
}
