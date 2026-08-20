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

  // Drag state for section reorder. A drag is pointer-driven: press a section's
  // handle, move, release. The section follows the pointer; on release the
  // drop lands between whichever two siblings the pointer sits between. The
  // fields track the dragged section, its pointer offset, and a live index.
  static var dragId: String = null;
  static var dragEl: Element = null;
  static var dragOffsetY: Float = 0;
  static var dragOrigTop: Float = 0;
  static var dragIndex: Int = 0;

  #if js
  public static function main() {
    // Expose the API to the bootstrap script inlined in the served page.
    // The names are the compiled (underscore-mangled) module paths: raw
    // js.Syntax.code cannot see dotted Haxe paths, which are not identifiers
    // in the emitted JS.
    js.Syntax.code("window.V = { init: kernel_eval_Web.init, press: kernel_eval_Web.press, edit: kernel_eval_Web.edit, checkout: kernel_eval_Web.checkout }");
    // Expose Eval + Parse on window for browser DevTools debugging and the
    // bin/eval-test.html parity harness. Read-only references; no behavior.
    js.Syntax.code("window.Eval = kernel_eval_Eval");
    js.Syntax.code("window.Parse = kernel_ir_Parse");
    js.Syntax.code("window.Eval_cellVal = kernel_eval_Eval.cellVal");
    js.Syntax.code("window.Eval_slotVal = kernel_eval_Eval.slotVal");
    js.Syntax.code("window.Eval_renderView = kernel_eval_Eval.renderView");
    js.Syntax.code("window.Eval_init = kernel_eval_Eval.init");
    js.Syntax.code("window.Eval_pulse = kernel_eval_Eval.pulse");
    js.Syntax.code("window.Val = kernel_ir_Val");
    js.Syntax.code("window.Slot = kernel_ir_Slot");
  }

  // Initialize the runtime with the document JSON. Called by the bootstrap
  // after the DOM is ready.
  public static function init(docJson: String): Void {
    switch Parse.parseApp(docJson) {
      case PApp(app):
        rt = Eval.init(app);
        root = Browser.document.body;
        wire(root, null);
        wireDrag();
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

  // Wire section reorder by drag. Each section (`#page > div`) gets a handle;
  // pressing it starts a pointer drag. Delegated from the page root so handles
  // added later (none today — the page is static) still land. The drag itself
  // is tracked with document-level move/up listeners added on pointerdown.
  static function wireDrag(): Void {
    var page = Browser.document.getElementById("page");
    if (page == null) return;
    var sections = page.children;
    for (i in 0...sections.length) {
      var sec = sections[i];
      var handle = Browser.document.createDivElement();
      handle.className = "valoric-handle";
      handle.setAttribute("data-section", sec.id);
      // The handle sits at the top edge of its section; pointerdown on it
      // (not on the section's own content) begins the drag.
      handle.addEventListener("pointerdown", function(e: js.html.PointerEvent) {
        e.preventDefault();
        e.stopPropagation();
        startDrag(sec, e);
      });
      sec.classList.add("valoric-section");
      sec.insertBefore(handle, sec.firstChild);
    }
  }

  // Begin dragging a section. Records the section, the pointer's offset within
  // it, and its current index, then attaches move/up listeners to track it.
  static function startDrag(sec: Element, e: js.html.PointerEvent): Void {
    dragId = sec.id;
    dragEl = sec;
    // Capture the section's natural top (no transform yet) and the pointer's
    // offset within it, so the drag tracks the hand without jump.
    dragOrigTop = sec.getBoundingClientRect().top;
    dragOffsetY = e.clientY - dragOrigTop;
    dragIndex = indexOfSection(sec);
    sec.classList.add("valoric-dragging");
    sec.style.zIndex = "1";
    Browser.document.addEventListener("pointermove", onDragMove);
    Browser.document.addEventListener("pointerup", onDragUp);
  }

  // While dragging: the section follows the pointer's Y, clamped to the page's
  // vertical span, and the drop index tracks which gap the pointer sits in.
  // The translate is relative to the section's natural top (dragOrigTop),
  // which is stable — reading getBoundingClientRect() mid-drag would include
  // the very transform we're applying and make the section chase its own tail.
  static function onDragMove(e: js.html.PointerEvent): Void {
    if (dragEl == null) return;
    var page = Browser.document.getElementById("page");
    if (page == null) return;
    var pr = page.getBoundingClientRect();
    var h = dragEl.getBoundingClientRect().height;
    var y = e.clientY - dragOffsetY;
    // Clamp so the section can't be dragged past either edge of the page.
    if (y < pr.top) y = pr.top;
    if (y > pr.bottom - h) y = pr.bottom - h;
    dragEl.style.transform = 'translateY(${y - dragOrigTop}px)';
    dragIndex = dropIndex(page, e.clientY);
  }

  // On release: commit the reorder to the runtime if the index changed, then
  // clear the drag state. reorder() re-sequences the DOM, so any transform we
  // applied here is discarded.
  static function onDragUp(e: js.html.PointerEvent): Void {
    if (dragEl != null) {
      var to = dragIndex;
      dragEl.classList.remove("valoric-dragging");
      dragEl.style.transform = "";
      dragEl.style.zIndex = "";
      reorder(dragId, to); // no-op when the index is unchanged
    }
    Browser.document.removeEventListener("pointermove", onDragMove);
    Browser.document.removeEventListener("pointerup", onDragUp);
    dragId = null;
    dragEl = null;
  }

  // The visual index of a section among the page's direct children. The handle
  // counts as a child of the section, not the page, so page.children are the
  // sections in their current DOM order (which matches pos order on screen).
  static function indexOfSection(sec: Element): Int {
    var parent = sec.parentElement;
    if (parent == null) return 0;
    var i = 0;
    for (c in parent.children) {
      if (c == sec) return i;
      i++;
    }
    return 0;
  }

  // Which gap the pointer's Y lands in: the index among siblings where the
  // dragged section would drop. Each sibling's midline is the decision
  // boundary — above a midline inserts before it, below inserts after.
  static function dropIndex(page: Element, pointerY: Float): Int {
    var i = 0;
    for (c in page.children) {
      if (c == dragEl) continue;
      var r = c.getBoundingClientRect();
      var mid = r.top + r.height / 2;
      if (pointerY < mid) return i;
      i++;
    }
    return i;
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

  // Reorder a section on the served page. The section (`#page > div`) keeps
  // its identity; only its position among its siblings changes. The change is
  // one structural step: Ir.reorderKids recomputes the moved child's fractional
  // pos, the runtime's document is updated, and the DOM nodes are re-sequenced
  // to match. In-memory only — the same seam press/edit use (the served page
  // carries no ledger). `to` is the target visual index among the siblings.
  public static function reorder(id: String, to: Int): Void {
    if (rt == null) return;
    var root = rt.app.root;
    var kids = kidsOf(root);
    if (kids == null) return;
    var moved = Ir.reorderKids(kids, id, to);
    if (moved == kids) return; // no-op (unknown id or same spot)
    rt.app = Ir.withRoot(rt.app, withKids(root, moved));
    reorderDom(moved);
  }

  // The kids of a container node, or null if the node has none. The page root
  // is a stack, so this is the list of sections the user drags.
  static function kidsOf(n: Node): Null<Array<ChildEntry>> {
    return switch n.k {
      case NStack(_, _, k): k;
      case NGrid(_, _, k): k;
      case NEach(_, k): k;
      case NScreen(_, k): k;
      case _: null;
    }
  }

  // A copy of a node with its kids replaced. Only the kids change; id, kind,
  // style and role are carried. The one field a reorder ever touches is pos,
  // which lives on each ChildEntry, so swapping the array is the whole change.
  static function withKids(n: Node, kids: Array<ChildEntry>): Node {
    return switch n.k {
      case NStack(d, g, _): {id: n.id, k: NStack(d, g, kids), style: n.style, role: n.role};
      case NGrid(c, g, _): {id: n.id, k: NGrid(c, g, kids), style: n.style, role: n.role};
      case NEach(s, _): {id: n.id, k: NEach(s, kids), style: n.style, role: n.role};
      case NScreen(a, _): {id: n.id, k: NScreen(a, kids), style: n.style, role: n.role};
      case _: n;
    }
  }

  // Re-sequence the section DOM nodes to match a reordered kid list. The
  // sections are the root's direct children (`#page > div`); moving a node
  // within its parent reorders it without a rebuild, so the build-up animation
  // state and any in-flight control wiring survive.
  static function reorderDom(kids: Array<ChildEntry>): Void {
    var page = Browser.document.getElementById("page");
    if (page == null) return;
    for (k in kids) {
      var el = Browser.document.getElementById(k.id);
      if (el != null) page.appendChild(el); // appendChild moves an existing node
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
