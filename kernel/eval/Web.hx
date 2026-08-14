package kernel.eval;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.canonical.Canonical;
import kernel.canonical.JsonValue;
import kernel.canonical.JsonObject;
import kernel.canonical.JsonArray;
import kernel.eval.Eval;

#if js
import js.Browser;
import js.html.Element;
import js.html.InputElement;
import js.html.MouseEvent;
import js.html.KeyboardEvent;
#end

// The web runtime. Embeds the kernel's evaluator in a served page so controls
// act. Buttons press, inputs edit, state changes, the DOM patches. The page
// is no longer a document — it is a running creation.
//
// Compile: haxe --class-path kernel --main kernel.eval.Web --js bin/kernel.js
//          --resource ds/tokens.json@tokens
//
// The served page includes this script and a bootstrap that calls V.init()
// with the document JSON. Every interaction flows through Eval.press or
// Eval.edit, producing a new Rt, and the DOM is patched to match.
class Web {
  static var rt: Rt;
  static var root: Element;

  #if js
  public static function main() {
    // Expose the API to the bootstrap script inlined in the served page.
    js.Syntax.code("window.V = { init: kernel.eval.Web.init, press: kernel.eval.Web.press, edit: kernel.eval.Web.edit, checkout: kernel.eval.Web.checkout }");
  }

  // Initialize the runtime with the document JSON. Called by the bootstrap
  // after the DOM is ready.
  public static function init(docJson: String): Void {
    switch Parse.parseApp(docJson) {
      case PApp(app):
        rt = Eval.init(app);
        root = Browser.document.body;
        wire(root, null);
      case PRefusal(r):
        // The page already shows the refusal; nothing to wire.
    }
  }

  // Wire DOM events to the evaluator. Event delegation: one listener per
  // event type on the root, walking up to find the actionable element.
  static function wire(el: Element, item: Null<Val>): Void {
    el.addEventListener("click", function(e: MouseEvent) {
      var btn = findUp(e.target, "button");
      if (btn == null) return;
      var id = btn.id;
      if (id == null) return;
      e.preventDefault();
      press(id);
    });

    el.addEventListener("input", function(e: js.html.Event) {
      var inp: InputElement = cast e.target;
      if (inp.tagName != "INPUT") return;
      var id = inp.id;
      if (id == null) return;
      edit(id, inp.value);
    });

    el.addEventListener("keydown", function(e: KeyboardEvent) {
      if (e.key != "Enter") return;
      var inp: InputElement = cast e.target;
      if (inp.tagName != "INPUT") return;
      var id = inp.id;
      if (id == null) return;
      e.preventDefault();
      edit(id, inp.value);
    });
  }

  // Press a button by its node id. Flows through Eval.press, patches the DOM.
  public static function press(id: String): Void {
    if (rt == null) return;
    switch Eval.press(rt, id) {
      case SOk(next):
        rt = next;
        patch();
      case SRefusal(r):
        // Show refusal in status area if present
        var status = Browser.document.getElementById("valoric-status");
        if (status != null) status.textContent = r.render();
      case SCheckout(list):
        checkout(list);
    }
  }

  // Edit an input by its node id. Flows through Eval.edit, patches the DOM.
  public static function edit(id: String, text: String): Void {
    if (rt == null) return;
    switch Eval.edit(rt, id, text) {
      case SOk(next):
        rt = next;
        patch();
      case SRefusal(r):
        var status = Browser.document.getElementById("valoric-status");
        if (status != null) status.textContent = r.render();
      case SCheckout(list):
        checkout(list);
    }
  }

  // Patch the DOM to match the current runtime state. Walks the tree and
  // updates text content, input values, and button labels. Preserves focus
  // and cursor position in the active input.
  static function patch(): Void {
    var active = Browser.document.activeElement;
    var activeId = active != null ? active.id : null;
    var selStart = 0;
    var selEnd = 0;
    if (activeId != null && active.tagName == "INPUT") {
      var inp: InputElement = cast active;
      selStart = inp.selectionStart;
      selEnd = inp.selectionEnd;
    }

    updateNode(rt.app.root, null);

    // Restore focus and cursor position
    if (activeId != null) {
      var el = Browser.document.getElementById(activeId);
      if (el != null && el != active) {
        el.focus();
        if (el.tagName == "INPUT") {
          var inp: InputElement = cast el;
          inp.setSelectionRange(selStart, selEnd);
        }
      }
    }
  }

  // Recursively update a node's DOM element to match the runtime state.
  static function updateNode(n: Node, item: Null<Val>): Void {
    var eid = item == null ? n.id : scoped(n.id, item);
    var el = Browser.document.getElementById(eid);
    if (el == null) return;

    switch n.k {
      case NText(_):
        var live = Eval.fieldSlot(rt, n.id, SText, item);
        var text = live != null ? live : (rt.slots.get(Eval.seat(n.id, SText)) != null ? rt.slots.get(Eval.seat(n.id, SText)) : "");
        if (el.textContent != text) el.textContent = text;

      case NButton(_, _):
        var live = Eval.fieldSlot(rt, n.id, SLabel, item);
        var label = live != null ? live : (rt.slots.get(Eval.seat(n.id, SLabel)) != null ? rt.slots.get(Eval.seat(n.id, SLabel)) : "");
        if (el.textContent != label) el.textContent = label;

      case NCheckout(_, _):
        // The label is authored, not bound — nothing to patch.

      case NInput(cell, _):
        var v = Eval.cellVal(rt, cell);
        var val = v != null ? switch v { case VStr(s): s; case _: ""; } : "";
        if (el.tagName == "INPUT") {
          var inp: InputElement = cast el;
          if (inp.value != val) inp.value = val;
        }

      case NStack(_, _, kids):
        for (kid in kids) updateEntry(kid, item);

      case NEach(src, kids):
        var items = switch rt.cells.get(src) { case VList(_, its): its; case _: []; };
        // A repeater whose row count changed is rebuilt; one whose rows only
        // changed value is patched in place, so typing inside a row survives.
        if (el.children.length != items.length * kids.length) {
          el.innerHTML = "";
          for (row in items) {
            for (kid in kids) {
              var html = renderNode(kid, row);
              el.insertAdjacentHTML("beforeend", html);
            }
          }
          wire(el, null);
        } else {
          for (row in items) {
            for (kid in kids) updateEntry(kid, row);
          }
        }

      case NGrid(_, _, kids):
        for (kid in kids) updateEntry(kid, item);

      // The screen that stands is the only one in the DOM, so a navigation
      // replaces the subtree rather than unhiding a sibling. A screen that did
      // not change is patched in place, so a field typed into it survives.
      case NScreen(at, kids):
        var only = Eval.shownKid(rt, at, kids);
        if (only == null) {
          el.innerHTML = "";
        } else if (el.children.length != 1 || el.children[0].id != (only.id : String)) {
          el.innerHTML = renderNode(only, item);
          wire(el, null);
        } else {
          updateEntry(only, item);
        }

      case NImg(_, _):
        // Images don't change at runtime
    }
  }

  static function updateEntry(e: ChildEntry, item: Null<Val>): Void {
    var n: Node = {id: e.id, k: e.k, style: e.style};
    updateNode(n, item);
  }

  static function renderNode(e: ChildEntry, item: Null<Val>): String {
    // Minimal HTML rendering for each items — delegates to Site.hx patterns
    var eid = item == null ? e.id : scoped(e.id, item);
    return switch e.k {
      case NText(_):
        var live = Eval.fieldSlot(rt, e.id, SText, item);
        var text = live != null ? Site.esc(live) : "";
        '<p id="$eid">$text</p>';
      case NButton(_, _):
        var live = Eval.fieldSlot(rt, e.id, SLabel, item);
        var label = live != null ? Site.esc(live) : "";
        '<button id="$eid">$label</button>';
      case NCheckout(label, _):
        '<button id="$eid">${Site.esc(label)}</button>';
      case NInput(cell, placeholder):
        var v = Eval.cellVal(rt, cell);
        var val = v != null ? switch v { case VStr(s): s; case _: ""; } : "";
        '<input id="$eid" placeholder="${Site.esc(placeholder)}" value="${Site.esc(val)}">';
      case NStack(dir, gap, kids):
        var inner = [for (kid in kids) renderNode(kid, item)].join("");
        '<div id="$eid">$inner</div>';
      case NEach(_, _):
        '<div id="$eid"></div>';
      case NGrid(_, _, kids):
        var inner = [for (kid in kids) renderNode(kid, item)].join("");
        '<div id="$eid">$inner</div>';
      case NScreen(at, kids):
        var only = Eval.shownKid(rt, at, kids);
        var inner = only == null ? "" : renderNode(only, item);
        '<div id="$eid">$inner</div>';
      case NImg(src, alt):
        '<img id="$eid" src="${Site.esc(src)}" alt="${Site.esc(alt)}">';
    }
  }

  static function scoped(id: NodeId, item: Val): NodeId {
    return switch Ir.resolve(item, [PField("key")]) {
      case VStr(k): Ir.scopeId(id, k);
      case _: id;
    }
  }

  static function keyOf(item: Val): String {
    return switch Ir.resolve(item, [PField("key")]) { case VStr(k): k; case _: "?"; };
  }

  // Walk up from an event target to find the nearest element with the given tag.
  static function findUp(target: Dynamic, tag: String): Null<Element> {
    var el: Element = cast target;
    while (el != null) {
      if (el.tagName == tag.toUpperCase()) return el;
      el = el.parentElement;
    }
    return null;
  }

  // POST the cart to the merchant's payment endpoint and redirect to the
  // returned checkout URL. The body is a flat array of cart rows — one object
  // per item — so the server builds line items without re-deriving the IR.
  static function checkout(list: String): Void {
    var rows: Array<JsonValue> = [];
    switch rt.cells.get(list) {
      case VList(_, items):
        for (item in items) switch item {
          case VRec(fields):
            var m = new Map<String, JsonValue>();
            for (k in fields.keys()) m.set(k, Ser.valJson(fields.get(k)));
            rows.push(new JsonObject(m));
          case _:
        }
      case _:
    }
    var body = Canonical.serialize(new JsonArray(rows));
    js.Syntax.code("fetch('/v0/checkout', {method:'POST', headers:{'Content-Type':'application/json'}, body: {0}}).then(function(r){return r.json()}).then(function(d){window.location.href = d.url})", body);
  }
  #end
}
