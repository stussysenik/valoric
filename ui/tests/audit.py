"""DOM audit of the served page.

Reads the dumped DOM of a real browser load and checks what only a live page
can answer: the first-render law was met, nothing threw, one workspace of six
regions stands, the surface is built out of named things, values and
commands, every control is reachable from the keyboard and legible in four
states, and the in-page self-test's verdicts came back clean.

Two literals here are laws, not style values: the 100ms first-render bound
(canon 12) and the 32-character chrome string ceiling (CLAUDE.md §Face Law).

Invocations: `audit.py <dom.html>` for the full audit of a ?selftest load;
`audit.py css <file>` for the four-state walk alone (the gate turns it on a
fixture missing one state to prove the walk can fail).
"""

import json
import os
import re
import sys

BOUND_MS = 100
MAX_CHARS = 32

# The states a control class owes beside its rest rule. The classes themselves
# are read from the page, never listed here — see four_states().
STATES = [":hover", ":active", ":focus-visible"]

# The grammar's vocabulary. None of it may reach a person's eyes.
GRAMMAR = ["cell", "edge", "node", "slot", "stack"]

# Prose tells. A tool labels and reports; it does not address, instruct, or
# excuse itself to the person using it.
PROSE = [
    r"\byou\b", r"\byour\b", r"press the", r"click", r"\berror\b",
    r"not built", r"\byet\b", r"coming soon", r"will be", r"so you can",
]

# The six regions of the one workspace, as DOM anchors.
REGIONS = [
    ("toolbar", r'class="top [a-z]+"'),
    # a panel is the same region at either of its two heights, so the anchor
    # ends at the side letter and lets the half-height class follow it
    ("structure", r'class="pane l[" ]'),
    ("artboard", r'class="cvwrap"'),
    ("rail", r'class="rail"'),
    ("inspector", r'class="pane l[" ]'),
    ("status", r'class="bar"'),
]

# The in-page self-test's verdict fields: laws a static dump cannot witness.
VERDICTS = [
    ("place", "a palette row places the part it names, and the document grew"),
    ("swap", "a mode switch swaps only the slot"),
    ("press", "presses run the app, never the document"),
    ("pop", "the publish popover carries its three rows"),
    ("share", "the publish verb has two homes and one popover, hung from the "
              "home that was pressed, dismissed by Escape or a press outside"),
    ("bound", "selection is one session value rendered on every page, and "
              "clearing it returns every page to the creation"),
    ("act", "the copy act lands in the status strip"),
    ("rows", "the selected row stays marked across a rebuild of the rows"),
    ("dense", "right-click collapses the rail to its icons, at token heights"),
    ("keep", "each page keeps its own panel state, with no animation"),
    ("low", "a panel and its separator halve together, per page"),
    ("frame", "the app is drawn inside a device frame, the largest region"),
    ("dev", "choosing a preset swaps the frame's box and its name, and holds"),
    ("part", "the insert list is the grammar's parts, and closes with the verb"),
    ("prop", "the inspector is the selection's values, the creation when there "
             "is none, and the same rows on every page"),
    ("told", "an inspector field commits one step, reads its new value back, "
             "and refuses a value off its scale"),
    ("keys", "a run of typing reaches the corpus as one key event per "
             "keystroke and the ledger as one step on commit, and a refused "
             "value is recorded with no step at all"),
    ("cat", "the palette names the grammar's parts, on the logic page only"),
    ("wire", "the logic is one drawn region, the largest on its page, "
             "carrying no word of chrome"),
    ("pick", "a press inside a part's rect on the logic graph takes that part, "
             "the inspector and the strip name it, and a press on empty "
             "lattice gives the selection back"),
    ("peek", "the logic page previews the running app in the device's own "
             "proportion, smaller than the graph, and its toggle takes it away"),
    ("undo", "undo walks the ledger to the state before the step, redo walks "
             "back down the branch, and a step after an undo forks it"),
    ("run", "the run button on the logic toolbar re-evaluates from genesis, "
             "resetting the evaluator without touching the document"),
    ("gutt", "the frame stands centered with a minimum gutter on all four "
              "sides at every panel state"),
    ("zero", "each panel carries its title row and its column area, regardless "
              "of how many rows stand inside it"),
    ("time", "the timeline stands on the Motion page with real time values "
              "and zero rows for the golden document"),
    ("play", "the play button on the motion toolbar advances evaluation time, "
              "one tick per frame, and the document stays unchanged"),
    ("chord", "the binding table is the key listener's only source: "
              "⌘1-⌘3 walk the pages by dispatch"),
    ("pal", "⌘K raises the palette: the page's registry under one field, "
            "fuzzy-ranked, Enter runs, Escape closes"),
    ("marg", "the page edge takes the derived margin and no panel-internal "
             "gutter exceeds it"),
]

# The device sizes the frame is allowed to stand at, read from the same token
# file the shell reads, so a frame drawn at a literal fails here.
TOKENS = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
    "ds", "tokens.json")

# The emitted stylesheet, linked rather than inlined: a token the shell reads
# in Haxe is proven to have reached the face here.
SHEET = os.path.join(os.path.dirname(TOKENS), "valoric.css")

# The grammar's own node kinds, read from the IR. The insert list owes one
# name per constructor at least, so a kind added to the algebra and left out
# of the list fails here rather than on someone's screen.
IR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
    "kernel", "ir", "Ir.hx")

# Regions that appear and disappear as values. A transition or an animation
# here would make a panel toggle a motion instead of a state change.
STILL = ["top", "pane", "body", "rows"]


def frames():
    """The device presets, read from the same token file the shell reads."""
    return json.load(open(TOKENS, encoding="utf-8"))["workbench"]["frame"]


def ladder():
    """Those presets ordered small to large, the order the dropdown owes."""
    tok = frames()
    return sorted(tok, key=lambda k: tok[k]["w"])


def node_kinds():
    """The NodeKind constructors the IR declares, each with its arguments."""
    src = open(IR, encoding="utf-8").read()
    body = re.search(r"enum NodeKind \{(.*?)\n\}", src, re.S).group(1)
    return re.findall(r"^\s*(\w+)\((.*)\);", body, re.M)


def sayable():
    """How many parts those constructors can be spoken as.

    A kind that carries a direction is named by the direction it runs in, so
    it stands as one part per Dir; every other kind is one part. Both counts
    come from the IR, so the list owes the grammar and not a literal.
    """
    dirs = len(re.findall(r"\w+;", re.search(
        r"enum Dir \{(.*?)\}", open(IR, encoding="utf-8").read(), re.S).group(1)))
    return sum(dirs if "dir: Dir" in a else 1 for _, a in node_kinds())


def field(dom, ident):
    # (?<!-) keeps data-id="x" from shadowing id="x"
    m = re.search(r'(?<!-)id="%s"[^>]*>([^<]*)<' % ident, dom)
    return m.group(1).strip() if m else None


def marks(html):
    """Labels of every button in a region, and those standing without an icon.

    A control is its icon and its word, so the label is read from the .word
    span — the button's first text run is the icon's markup, not its name.
    """
    labels, iconless = [], []
    for b in re.findall(r'<button class="ctl[^"]*"[^>]*>(.*?)</button>', html, re.S):
        w = re.search(r'<span class="word">([^<]*)</span>', b)
        label = (w.group(1) if w else re.sub(r"<[^>]+>", "", b)).strip()
        labels.append(label)
        if not re.search(r'<span class="ico">\s*<svg', b):
            iconless.append(label or "unnamed")
    return labels, iconless


def text_nodes(dom):
    body = re.sub(r"<(script|style)[^>]*>.*?</\1>", " ", dom, flags=re.S | re.I)
    return [t.strip() for t in re.findall(r">([^<>]+)<", body) if t.strip()]


def styles(dom):
    return " ".join(re.findall(r"<style[^>]*>(.*?)</style>", dom, flags=re.S | re.I))


def four_states(dom, fail):
    """Every control is legible in four states, and the roster is derived.

    A written list of control classes drifts from the chrome: a class added to
    the shell escapes the law until someone remembers the list. Both halves are
    read from the page instead — a class that declares any interaction state
    owes all of them, and every element marked `ctl` owes at least one class
    that has them, so a control styled in nothing fails here by name.
    """
    css = styles(dom)
    roster = sorted(set(re.findall(
        r"\.([a-z][\w-]*)(?::hover|:active|:focus-visible)", css)))
    whole = []
    for cls in roster:
        if not re.search(r"\.%s[\s,{]" % cls, css):
            fail("control class .%s has no rest state" % cls)
            continue
        gaps = []
        for state in STATES:
            m = re.search(r"\.%s%s\s*\{([^}]*)\}" % (cls, state), css)
            if not m or not m.group(1).strip():
                gaps.append(state)
        for state in gaps:
            fail("control class .%s is missing %s" % (cls, state))
        if not gaps:
            whole.append(cls)
    print("      control classes: %s, states: rest%s"
          % (", ".join("." + c for c in roster) or "none", "".join(STATES)))
    if not whole:
        fail("no control class is legible in four states")
    for attr in sorted(set(re.findall(r'class="([^"]*\bctl\b[^"]*)"', dom))):
        if not [c for c in attr.split() if c in whole]:
            fail("control .%s is legible in no state" % ".".join(attr.split()))


def css_only(path):
    dom = open(path, encoding="utf-8", errors="replace").read()
    state = {"ok": True}

    def fail(msg):
        print("FAIL: %s" % msg)
        state["ok"] = False

    four_states(dom, fail)
    return 0 if state["ok"] else 1


def main(path):
    dom = open(path, encoding="utf-8", errors="replace").read()
    state = {"ok": True}

    def fail(msg):
        print("FAIL: %s" % msg)
        state["ok"] = False

    fr = field(dom, "fr")
    if fr in (None, "", "—"):
        fail("the page never reported a first render")
    else:
        ms = float(fr)
        verdict = "within" if ms < BOUND_MS else "OVER"
        print("      first render: %s ms (%s the %d ms bound)" % (fr, verdict, BOUND_MS))
        if ms >= BOUND_MS:
            state["ok"] = False

    errs = field(dom, "errs")
    print("      problems reported: %s" % errs)
    if errs != "0":
        state["ok"] = False

    # ONE WORKSPACE — all six regions, present exactly once, no second one
    for name, anchor in REGIONS:
        n = len(re.findall(anchor, dom))
        if n != 1:
            fail("the %s region appears %d times, not once" % (name, n))
    print("      regions: %d of %d" % (
        sum(1 for _, a in REGIONS if len(re.findall(a, dom)) == 1), len(REGIONS)))
    if len(re.findall(r'id="wb"', dom)) != 1:
        fail("there is more than one workspace")

    # WHAT IS THIS — the thing on screen carries its own name
    name = re.search(r'class="appname"[^>]*>([^<]+)<', dom)
    print("      app name: %s" % (name.group(1) if name else "none"))
    if not name:
        fail("the app has no visible name")

    # WHAT CAN I DO — modes are labelled words, and commands are offered
    seg = re.search(r'<nav class="seg"[^>]*>(.*?)</nav>', dom, re.S)
    words = re.findall(r'<span class="word">([^<]+)</span>', seg.group(1) if seg else "")
    print("      modes: %s" % (", ".join(words) if words else "none"))
    if words != ["Design", "Logic", "Motion"]:
        fail("the mode switcher is not the three labelled modes")
    # the bottom rail carries exactly the four controls, in order, each one an
    # icon and its word — the icon alone is what the collapsed rail keeps
    rail = re.search(r'<footer class="rail">(.*?)</footer>', dom, re.S)
    if not rail:
        fail("the bottom rail is not in the page")
    else:
        rlabels, iconless = marks(rail.group(1))
        print("      rail: %s" % (", ".join(rlabels) or "none"))
        if rlabels != ["Design", "Logic", "Motion", "Publish"]:
            fail("the bottom rail is not the four labelled controls")
        if iconless:
            fail("rail controls carry no icon: %s" % ", ".join(iconless))

    # the toolbar is the page's own: a toggle per side panel, each a labelled
    # icon like the rail's controls, plus the Publish verb
    top = re.search(r'<header class="top ([a-z]+)">(.*?)</header>', dom, re.S)
    if not top:
        fail("the toolbar is not in the page")
    else:
        tlabels, ticonless = marks(top.group(2))
        pins = re.findall(r'<button class="ctl cmd pin"[^>]*>.*?'
                          r'<span class="word">([^<]*)</span>', top.group(2), re.S)
        print("      toolbar (%s): %s" % (top.group(1), ", ".join(tlabels) or "none"))
        if pins != ["Inspector", "Layers"]:
            fail("the Design toolbar is not inspector-left / structure-right")
        if ticonless:
            fail("toolbar controls carry no icon: %s" % ", ".join(ticonless))
        if "Publish" not in tlabels:
            fail("the Publish verb is not on the toolbar")
        if tlabels[-1:] != ["Publish"]:
            fail("the Publish verb is not at the toolbar's trailing edge: %s"
                 % (tlabels[-1] if tlabels else "none"))
        if len(re.findall(r'aria-pressed=', top.group(2))) != len(pins):
            fail("a panel toggle does not report whether its panel is shown")

    # the publish verb has two homes and no more — the page's toolbar and the
    # rail — both the same control class, so a third rendering of the command
    # fails here. Its popover is chrome beside a control, never a modal.
    homes = len(re.findall(r'<button class="ctl cmd pub"', dom))
    if homes != 2:
        fail("the publish verb does not stand in its two homes: %d" % homes)
    if re.search(r"<dialog|aria-modal", dom):
        fail("a popover stands as a modal")

    # the preset is the toolbar's rendering of the device: one option per
    # device the tokens carry, small to large, exactly one of them chosen. A
    # dropdown written from a literal list drifts from the tokens and fails
    # here rather than on someone's screen.
    chosen = None
    dd = re.search(r'<select class="ctl cmd dev"(.*?)</select>', dom, re.S)
    if not dd:
        fail("the toolbar carries no device preset")
    else:
        opts = re.findall(r'<option value="([a-z]+)"([^>]*)>', dd.group(1))
        picked = [k for k, a in opts if "selected" in a]
        print("      presets: %s, chosen: %s"
              % (", ".join(k for k, _ in opts) or "none", picked or "none"))
        if [k for k, _ in opts] != ladder():
            fail("the preset does not name the devices the tokens carry, "
                 "small to large: %s" % ", ".join(k for k, _ in opts))
        if len(picked) != 1:
            fail("the preset does not report one chosen device")
        else:
            chosen = picked[0]

    # the Insert verb offers what the artboard can hold: a labelled control on
    # the toolbar and, under it, one named row per part. The list is the
    # grammar's — every kind the IR declares is named, and every kind the
    # document already shows is offered — so a hand-written list drifts and
    # fails here rather than standing wrong on someone's screen.
    add = re.search(r'<button class="ctl cmd add"[^>]*>.*?'
                    r'<span class="word">([^<]*)</span>', dom, re.S)
    if not add or add.group(1) != "Insert":
        fail("the toolbar carries no insert verb")
    ins = re.search(r'<div class="pop ins"[^>]*>(.*?)</header>', dom, re.S)
    if not ins:
        fail("the insert verb offers no parts")
    else:
        # The row is a button, not a div: a listed part that cannot be placed is
        # the D44 defect, so the shape that proves the act is what is matched.
        offered = re.findall(
            r'<button class="prow cat"[^>]*><span class="pk">([^<]*)</span></button>',
            ins.group(1))
        print("      insert: %s" % (", ".join(offered) or "none"))
        bad = [p for p in offered
               if not p or len(p) > MAX_CHARS or len(p.split()) != 1
               or p[0] != p[0].upper()]
        if bad:
            fail("an offered part is not a noun: %s" % ", ".join(bad or ["unnamed"]))
        if len(offered) != len(set(offered)):
            fail("the insert list names a part twice")
        if len(offered) != sayable():
            fail("the insert list names %d parts against the %d the grammar "
                 "can be spoken as" % (len(offered), sayable()))
        missing = sorted(set(re.findall(r'<span class="k">([^<]+)</span>', dom))
                         - set(offered))
        if missing:
            fail("a part the document holds is not offered: %s" % ", ".join(missing))

    # each panel carries its own height toggle at the top-right of its title
    # row: one labelled icon, reporting which of the two heights it stands at
    titles = re.findall(r'<div class="ptitle">(.*?)</div>', dom, re.S)
    if len(titles) != 2:
        fail("the two panels do not each carry a title row")
    for t in titles:
        hlabels, hiconless = marks(t)
        if hlabels != ["Half"]:
            fail("a panel title row is not its one height toggle: %s"
                 % (", ".join(hlabels) or "none"))
        if hiconless:
            fail("a panel height toggle carries no icon: %s" % ", ".join(hiconless))
        if not re.search(r'class="ctl cmd half"[^>]*aria-pressed=', t):
            fail("a panel height toggle does not report its height")
    # the structure panel is the document's node list: a row per node, each
    # row a named kind carrying its value, one row marked, and the strip
    # counting the rows that stand and naming the one that is marked
    rows = re.findall(r'<button class="ctl node"([^>]*)>(.*?)</button>', dom, re.S)
    if not rows:
        fail("the structure panel stands without its rows")
    else:
        print("      layers: %d rows" % len(rows))
        bare = [i for i, (_, b) in enumerate(rows)
                if not re.search(r'<span class="k">[^<]+</span>', b)
                or not re.search(r'<span class="v">', b)]
        if bare:
            fail("a layer row is not a named kind with its value: row %s"
                 % ", ".join(str(i) for i in bare))
        cnt = re.search(r'<b id="cnt">([^<]*)</b>', dom)
        if not cnt or cnt.group(1) != str(len(rows)):
            fail("the strip counts %s layers against %d rows"
                 % (cnt.group(1) if cnt else "nothing", len(rows)))
        marked = [b for a, b in rows if 'aria-current="true"' in a]
        strip = re.search(r'<span id="sel">([^<]*)</span>', dom)
        if len(marked) != 1:
            fail("the selection is not one marked row: %d marked" % len(marked))
        elif not strip or re.search(
                r'<span class="k">([^<]*)</span>', marked[0]).group(1) != strip.group(1):
            fail("the marked row and the status strip name different nodes")

    # the centre is a device frame, not a bare stage: the label stands above
    # the frame as chrome, the frame's box is the size its token names, and
    # inside the boundary there is the running app and nothing else
    stage = re.search(r'<div class="stage">\s*'
                      r'<div class="frame-label">([^<]*)</div>\s*'
                      r'<div class="device-frame"([^>]*)>\s*'
                      r'<div class="cvwrap">\s*<canvas', dom)
    if not stage:
        fail("the app is not drawn inside a device frame under its own label")
    else:
        label = stage.group(1).strip()
        size = re.search(r"width:\s*(\d+)px;\s*height:\s*(\d+)px", stage.group(2))
        print("      frame: %s %s" % (label, size.group(0) if size else "unsized"))
        if not label or len(label) > MAX_CHARS:
            fail("the frame label is not a noun within %d characters" % MAX_CHARS)
        tok = frames()
        want = tok.get(label.lower())
        if not want:
            fail("the frame label names no device the tokens carry: %s" % label)
        bez = json.load(open(TOKENS, encoding="utf-8"))["workbench"]["bezel"]
        bd = bez["band"]
        if not size or [int(size.group(1)), int(size.group(2))] != [want["w"] + bd * 2, want["h"] + bd * 2]:
            fail("the %s frame is not the size its token names" % label)
        if chosen and chosen != label.lower():
            fail("the preset and the frame name different devices: %s, %s"
                 % (chosen, label))
        # the device frame carries a bezel: border, radius and background
        # from tokens, so a screenshot reads the device without narration
        bez = json.load(open(TOKENS, encoding="utf-8"))["workbench"]["bezel"]
        attr = stage.group(2)
        bd = bez["band"]
        dev = bez.get(label.lower())
        if dev:
            # chrome emits rgb() in inline styles, so match by value, not format
            want_border = "border: %dpx solid" % bd
            if want_border not in attr:
                fail("the %s frame bezel is not %dpx" % (label, bd))
            if "border-radius: %dpx" % dev["radius"] not in attr:
                fail("the %s frame radius is not %dpx" % (label, dev["radius"]))
            if "box-sizing: border-box" not in attr:
                fail("the %s frame does not use border-box" % label)

    names = re.findall(r'<span class="pt">([^<]*)</span>', dom)
    print("      panels: %s" % (", ".join(names) or "none"))
    if len(names) != 2 or not all(names):
        fail("a panel stands without its name")

    # the inspector states the selection: a name and a value per row, its own
    # word in its title row — the same word the toolbar's toggle carries, so
    # one panel is never two names — and no control among the values
    left = re.search(r'<aside class="pane l[" ][^>]*>(.*?)</aside>', dom, re.S)
    if not left:
        fail("the page carries no inspector")
    else:
        pane = left.group(1)
        word = re.search(r'<span class="pt">([^<]*)</span>', pane)
        pins = re.findall(r'<button class="ctl cmd pin"[^>]*aria-label="([^"]*)"', dom)
        # Custom parsing for rows because regex is too fragile with selects
        raw_props = re.findall(r'<div class="prop"><span class="pk">([^<]*)</span>(.*?</div>)', pane)
        rows = []
        for pk, pv_html in raw_props:
            pv = ""
            m_select = re.search(r'<option[^>]*selected[^>]*>([^<]*)</option>', pv_html)
            m_input = re.search(r'value="([^"]*)"', pv_html)
            m_span = re.search(r'<span[^>]*class="pv"[^>]*>([^<]*)</span>', pv_html)
            if m_select: pv = m_select.group(1)
            elif m_input: pv = m_input.group(1)
            elif m_span: pv = m_span.group(1)
            rows.append((pk, pv))
        print("      inspector (%s): %s" % (
            word.group(1) if word else "unnamed",
            ", ".join("%s %s" % r for r in rows) or "none"))
        if not word or not pins or word.group(1) != pins[0]:
            fail("the inspector and its toggle name the panel differently: %s, %s"
                 % (word.group(1) if word else "none", pins[0] if pins else "none"))
        if not rows:
            fail("the inspector states nothing about the selection")
        if len(re.findall(r'<div class="prop">', pane)) != len(rows):
            fail("an inspector row stands without its name or its value")
        for k, v in rows:
            if not k or len(k) > MAX_CHARS:
                fail("an inspector row is not a name and a value: %s, %s" % (k, v))
            if " " in k or not k[:1].isupper():
                fail("an inspector row is not named by a noun: %s" % k)
    # the halved panel and the separator beside it are one state: one rule
    # names both and sets the height, so they can never disagree on screen
    half = re.search(r"([^{}]*\.pane\.half[^{}]*)\{([^}]*)\}", styles(dom))
    if not half:
        fail("no rule takes a panel to half height")
    elif ".grip.half" not in half.group(1) or "height" not in half.group(2):
        fail("the half-height rule does not take the separator with the panel")

    # Zero-state composure: every panel carries its title row and its column
    # area regardless of how many rows stand inside it, so an empty panel reads
    # as structure (an instrument surface with a label and a work area) rather
    # than collapsing or offering a sentence about the emptiness.
    for side, name in [("l", "inspector"), ("r", "structure")]:
        pane = re.search(
            r'<aside class="pane %s["\'][^>]*>(.*?)</aside>' % side, dom, re.S)
        if not pane:
            fail("the %s panel is not on the page" % name)
        else:
            inner = pane.group(1)
            if not re.search(r'<div class="ptitle">', inner):
                fail("the %s panel carries no title row" % name)
            if not re.search(r'<span class="pt">', inner):
                fail("the %s panel's title row carries no name" % name)
            if not re.search(r'<div class="rows">', inner):
                fail("the %s panel carries no column area" % name)
            # no sentence about emptiness — the face is structure, not prose
            words = " ".join(re.findall(r'>([^<>]+)<', inner)).lower()
            for phrase in ["no layers", "no selection", "nothing here", "empty"]:
                if phrase in words:
                    fail("the %s panel reads as a sentence: \"%s\"" % (name, phrase))

    # the palette's rows are rows of the same tool: one rule sets the box for
    # the layers, the inspector and the palette, so the panel that names the
    # parts cannot drift to metrics of its own
    row = re.search(r"([^{}]*\.cat[^{}]*)\{([^}]*)\}", styles(dom))
    if not row:
        fail("no rule sets the palette rows")
    elif ".node" not in row.group(1) or "--wb-row" not in row.group(2):
        fail("the palette rows do not stand at the row height the panels share")

    # the logic region carries geometry and nothing else: the lattice it
    # stands on is drawn by the projection, so chrome that paints a surface of
    # its own is a second derivation of the same picture
    graph = re.search(r"[^{}]*\.graph[\s,{][^{}]*\{([^}]*)\}", styles(dom))
    if not graph:
        fail("no rule sets the logic region")
    else:
        for prop in ("background", "border", "box-shadow"):
            if prop in graph.group(1):
                fail("the logic region paints itself in chrome: %s" % prop)
    if not re.search(r"\.gv[\s,{]", styles(dom)):
        fail("the logic region holds no drawn surface")

    # the preview is the device frame at another size, so its rule carries the
    # gap above it and nothing else: a paint of its own would be a second
    # device frame, and a height of its own would leave the token behind
    peek = re.search(r"[^{}]*\.stage\.peek[\s,{][^{}]*\{([^}]*)\}", styles(dom))
    if not peek:
        fail("no rule places the device preview")
    else:
        for prop in ("background", "border", "box-shadow", "height"):
            if prop in peek.group(1):
                fail("the device preview stands apart from the device frame: %s"
                     % prop)
    want = json.load(open(TOKENS, encoding="utf-8"))["workbench"]["preview"]
    got = re.search(r"--wb-preview:\s*(\d+)px",
                    open(SHEET, encoding="utf-8").read())
    if not got or int(got.group(1)) != want:
        fail("the preview height is not the %dpx the tokens name" % want)

    # bezel tokens are emitted to the stylesheet so the frame reads as device
    bez = json.load(open(TOKENS, encoding="utf-8"))["workbench"]["bezel"]
    sheet = open(SHEET, encoding="utf-8").read()
    if "--wb-bezel-band: %dpx" % bez["band"] not in sheet:
        fail("the bezel band is not %dpx in the emitted stylesheet" % bez["band"])
    for dev, spec in bez.items():
        if dev == "band": continue
        if "--wb-bezel-%s-radius: %dpx" % (dev, spec["radius"]) not in sheet:
            fail("the %s bezel radius is not in the emitted stylesheet" % dev)
        if "--wb-bezel-%s-color: %s" % (dev, spec["color"]) not in sheet:
            fail("the %s bezel color is not in the emitted stylesheet" % dev)

    # the gutter token is emitted to the stylesheet and the centre rule binds
    # it as the stage padding, so the frame has measured clearance everywhere
    want_g = json.load(open(TOKENS, encoding="utf-8"))["workbench"]["gutter"]
    if "--wb-gutter: %dpx" % want_g not in sheet:
        fail("the gutter is not %dpx in the emitted stylesheet" % want_g)

    # the centre stage area carries the desk surface, one step from the panels
    center = re.search(r"\.center[\s,{][^{}]*\{([^}]*)\}", styles(dom))
    if not center:
        fail("no rule sets the centre stage area")
    else:
        if "--wb-gutter" not in center.group(1):
            fail("the centre stage is not padded by the gutter token")
        if "--semantic-surface-desk" not in center.group(1):
            fail("the centre stage does not sit on the desk surface")

    # the desk is a step of the neutral ramp away from the panels beside it:
    # two roles, two token names, one achromatic ramp. A stage painted in the
    # panel's own surface leaves the frame standing on nothing, and a tinted
    # neutral reads as a template rather than as chrome.
    pane = re.search(r"\.pane[\s,{][^{}]*\{([^}]*)\}", styles(dom))
    if not pane:
        fail("no rule sets the panel surface")
    elif "--semantic-surface-raised" not in pane.group(1):
        fail("the panels do not sit on the raised surface")
    sem = json.load(open(TOKENS, encoding="utf-8"))["semantic"]
    desk, raised = sem["surface-desk"], sem["surface-raised"]
    if desk == raised:
        fail("the stage and the panels stand on one surface: %s" % desk)
    if desk.rsplit("-", 1)[0] != raised.rsplit("-", 1)[0]:
        fail("the stage and the panels come from different ramps: %s, %s"
             % (desk, raised))
    print("      surfaces: stage %s, panel %s" % (desk, raised))

    # both rail heights and every page's toolbar height come from tokens,
    # never a literal — the measured heights are the verdicts below
    css = styles(dom)
    binds = [(r"\.rail\s*\{", "--wb-rail"),
             (r"\.rail\.icons\s*\{", "--wb-rail-icon-only")]
    binds += [(r"\.top\.%s\s*\{" % p, "--wb-page-%s-toolbar" % p)
              for p in ("design", "logic", "motion")]
    for sel, var in binds:
        m = re.search(r"%s([^}]*)\}" % sel, css)
        if not m or "var(%s)" % var not in m.group(1):
            fail("a chrome height is not bound to %s" % var)

    # panels appear and disappear as values: nothing animates them
    for cls in STILL:
        for rule in re.findall(r"\.%s[\s.,:{][^{}]*\{([^}]*)\}" % cls, css):
            if "transition" in rule or "animation" in rule:
                fail("the .%s region animates between states" % cls)

    # the parts are listed, named by what they are, and selectable
    parts = re.findall(r'data-id="([^"]+)"', dom)
    kinds = re.findall(r'<span class="k">([^<]+)</span>', dom)
    print("      parts: %d (%s)" % (len(parts), ", ".join(kinds)))
    if len(parts) < 3:
        fail("the app's parts are not all listed")
    if len(kinds) != len(parts):
        fail("a listed part is not named by what it is")

    # WHAT JUST HAPPENED — properties and status carry values, not sentences
    props = re.findall(r'<(?:span|input|select)[^>]*class="pv"[^>]*>', dom)
    print("      properties: %d" % len(props))
    if len(props) < 2:
        fail("the properties panel shows nothing about the selection")
    if field(dom, "cnt") in (None, "", "0"):
        fail("the status strip does not report the part count")

    # the laws only the running page can witness, verdicts from the self-test
    for ident, law in VERDICTS:
        v = field(dom, ident)
        print("      selftest %s: %s" % (ident, v or "—"))
        if v != "ok":
            fail("the self-test did not prove: %s" % law)

    # every control class is legible in four states, from tokens
    four_states(dom, fail)

    # the compiler's words never reach the surface
    nodes = text_nodes(dom)
    text = " ".join(nodes).lower()
    leaked = [w for w in GRAMMAR if re.search(r"\b%ss?\b" % w, text)]
    if leaked:
        fail("grammar vocabulary is visible: %s" % ", ".join(leaked))
    else:
        print("      grammar vocabulary on screen: none")

    # neither does prose: no address, no instruction, no excuse, no sentences
    prose = [p for p in PROSE if re.search(p, text)]
    if prose:
        fail("the surface reads as prose: %s" % ", ".join(prose))
    longest = max(len(t) for t in nodes) if nodes else 0
    print("      strings: %d, longest %d chars" % (len(nodes), longest))
    over = [t for t in nodes if len(t) > MAX_CHARS]
    if over:
        fail("chrome strings over the %d-character ceiling: %s"
             % (MAX_CHARS, " | ".join(over)))

    # every chrome control is natively focusable: a <button>, or a deliberate
    # tabindex. A div you can only click is a hole in the keyboard walk.
    holes = []
    for tag, attrs in re.findall(r'<(\w+)([^>]*class="[^"]*\bctl\b[^"]*"[^>]*)>', dom):
        if tag != "button" and "tabindex" not in attrs:
            holes.append(tag)
    controls = len(re.findall(r'class="[^"]*\bctl\b[^"]*"', dom))
    print("      controls: %d, unreachable: %d" % (controls, len(holes)))
    if holes:
        fail("not keyboard reachable: %s" % ", ".join(holes))
    if controls < 5:
        fail("the chrome is missing controls")

    if 'role="separator"' not in dom:
        fail("the panel resize affordance is not exposed as a separator")

    return 0 if state["ok"] else 1


if __name__ == "__main__":
    if sys.argv[1] == "css":
        sys.exit(css_only(sys.argv[2]))
    sys.exit(main(sys.argv[1]))
