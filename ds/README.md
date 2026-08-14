# ds/ — the face subsystem (token pack · CSS emission · modes · lint)

OWNS:
The single token store and its two renderings. `ds/tokens.json` (the typed scale
— type, stroke, radius, elevation, space, motion, measure, track, weight, and
the four crayon ramps), `ds/Canon.hx` (the token serializer — key-sorted,
whitespace-free, byte-identical round-trip; admits floats like
`hairline.retina: 0.5`, which the ledger's `kernel.canonical` refuses, so the
pack is held to this form and not that one), `ds/Emit.hx` (`Site.css(data)` →
`ds/valoric.css`; the stylesheet is one rendering of the pack, the served page
the other, so a token added once reaches both), and the mode packs `ds/modes/`
(`clay`/`editorial`/`brutal`/`essential.json`). A token the design system lacks
does not compile and needs no runtime check.

REFUSES:
- Will not carry a raw hex literal, a `font-size` declaration outside
  `ds/valoric.css`, or a colour group inside a mode pack — `ds/lint.sh` refuses
  them (Palette law: surfaces stay achromatic, the four crayons only mark state).
- Will not reformat the pack silently — `ds.Canon` names the first diverging
  byte on drift and exits non-zero.
- Will not let emission be non-deterministic — `verify_ds.sh` runs `ds.Emit`
  twice and diffs the output.

INTERFACE:
Neighbors read `ds/tokens.json` as the source of truth: `ui/` through
`Backend.Tok` (built with `--resource ds/tokens.json@tokens`), `kernel/scale`
through `Scale.Paint`/`TypeStep`/`Prop`, `kernel/eval/Site.hx` through
`Site.css`. `ds/valoric.css` is generated (`haxe --class-path . --run ds.Emit`),
never authored. `ds/lint.sh` is also called by `ui/verify_canvas.sh` to prove the
token law over `ui/`.

DONE-LIST:
Mechanically proven, with gates:
- `ds/verify_ds.sh` — (1) `haxe --class-path . --run ds.Canon` canonical
  round-trip; (2) emission stability (two runs byte-identical); (3) `ds/lint.sh`.
- `ds/lint.sh` — hex literals, font-size declarations, colour groups in modes;
  `LINT_DIRS` overrides so the canvas gate points it at a dirty fixture to prove
  it can fail.
- `NOT PROVEN`: whether the face looks or feels — that is the live review; this
  gate proves the pack is canonical, deterministic, and lint-clean.
