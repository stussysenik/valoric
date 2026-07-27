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

import re
import sys

BOUND_MS = 100
MAX_CHARS = 32

# Every control class in the chrome, each owing four distinct states.
CONTROLS = ["tab", "cmd", "node", "grip"]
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
    ("toolbar", r'class="top"'),
    ("structure", r'class="pane l"'),
    ("artboard", r'class="cvwrap"'),
    ("rail", r'class="rail"'),
    ("inspector", r'class="pane r"'),
    ("status", r'class="bar"'),
]

# The in-page self-test's verdict fields: laws a static dump cannot witness.
VERDICTS = [
    ("swap", "a mode switch swaps only the slot"),
    ("press", "presses run the app, never the document"),
    ("pop", "the publish popover carries its three rows"),
    ("act", "the copy act lands in the status strip"),
    ("dense", "right-click collapses the rail to its icons, at token heights"),
]


def field(dom, ident):
    # (?<!-) keeps data-id="x" from shadowing id="x"
    m = re.search(r'(?<!-)id="%s"[^>]*>([^<]*)<' % ident, dom)
    return m.group(1).strip() if m else None


def text_nodes(dom):
    body = re.sub(r"<(script|style)[^>]*>.*?</\1>", " ", dom, flags=re.S | re.I)
    return [t.strip() for t in re.findall(r">([^<>]+)<", body) if t.strip()]


def styles(dom):
    return " ".join(re.findall(r"<style[^>]*>(.*?)</style>", dom, flags=re.S | re.I))


def four_states(dom, fail):
    css = styles(dom)
    for cls in CONTROLS:
        base = re.search(r"\.%s[\s,{]" % cls, css)
        if not base:
            fail("control class .%s has no rest state" % cls)
            continue
        for state in STATES:
            m = re.search(r"\.%s%s\s*\{([^}]*)\}" % (cls, state), css)
            if not m or not m.group(1).strip():
                fail("control class .%s is missing %s" % (cls, state))
    print("      control classes: %s, states: rest%s"
          % (", ".join("." + c for c in CONTROLS), "".join(STATES)))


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
        btns = re.findall(r'<button class="ctl[^"]*"[^>]*>(.*?)</button>',
                          rail.group(1), re.S)
        rlabels, iconless = [], []
        for b in btns:
            w = re.search(r'<span class="word">([^<]*)</span>', b)
            label = (w.group(1) if w else re.sub(r"<[^>]+>", "", b)).strip()
            rlabels.append(label)
            if not re.search(r'<span class="ico">\s*<svg', b):
                iconless.append(label or "unnamed")
        print("      rail: %s" % (", ".join(rlabels) or "none"))
        if rlabels != ["Design", "Logic", "Motion", "Publish"]:
            fail("the bottom rail is not the four labelled controls")
        if iconless:
            fail("rail controls carry no icon: %s" % ", ".join(iconless))

    # both rail heights come from the workbench.rail token pair, never a
    # literal — the measured heights themselves are the dense verdict below
    css = styles(dom)
    for sel, var in ((r"\.rail\s*\{", "--wb-rail"),
                     (r"\.rail\.icons\s*\{", "--wb-rail-icon-only")):
        m = re.search(r"%s([^}]*)\}" % sel, css)
        if not m or "var(%s)" % var not in m.group(1):
            fail("the rail height is not bound to %s" % var)

    cmds = re.findall(r'<button class="ctl cmd[^"]*"[^>]*>([^<]*)', dom)
    print("      commands: %s" % (", ".join(c.strip() for c in cmds) or "none"))
    if "Publish" not in [c.strip() for c in cmds]:
        fail("the Publish verb is not on the toolbar")
    if not cmds:
        fail("the page offers no labelled command")

    # the parts are listed, named by what they are, and selectable
    parts = re.findall(r'data-id="([^"]+)"', dom)
    kinds = re.findall(r'<span class="k">([^<]+)</span>', dom)
    print("      parts: %d (%s)" % (len(parts), ", ".join(kinds)))
    if len(parts) < 3:
        fail("the app's parts are not all listed")
    if len(kinds) != len(parts):
        fail("a listed part is not named by what it is")

    # WHAT JUST HAPPENED — properties and status carry values, not sentences
    props = re.findall(r'<span class="pv">([^<]*)</span>', dom)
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
