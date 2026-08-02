package kernel.emit.skins;

import haxe.ds.Option;
import kernel.emit.Skin.Coat;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// One class per property value, from a table that is a function of `Scale` and
// of nothing else. Where `sheet` names the document's parts, this names the
// scale's ranks: `pad-m`, `fg-ink-30`, `step-3` mean the same thing on every
// page, so the sheet is the same bytes for every project and a second document
// adds no rule.
//
// A node's classes are its set properties, one each. The declarations behind a
// class are `Skin.decls` over the style that sets only that property, which is
// what makes the union of a node's classes equal to the block `inline` writes:
// `cssOf` is a sequence of independent switches, so splitting a style into its
// properties and rejoining the pieces is the identity.
//
// Two orders are load-bearing and neither is alphabetical.
//   * Rule order in the sheet is `cssOf`'s field order, because `step` writes
//     the `font` shorthand and a shorthand resets `font-family` and
//     `font-weight`. Inline, the later declaration wins; here the later rule
//     does, so the family and weight rules must follow the step rule.
//   * `border` is one class over the pair, not two over the halves. Both halves
//     write the same `border` shorthand, so `rule-hair` beside `tint-blue-40`
//     would resolve to whichever rule the sheet wrote last and lose the other
//     half.
class Util implements kernel.emit.Skin {
  public function new() {}

  public function name(): String return "util";

  // The frame's own declarations stay on the element: `display`, `gap` and
  // `grid-template-columns` are the frame's, not the scale's, so no rank names
  // them and no class can carry them. They collide with nothing the table
  // writes, so the element's block and its classes never contest a property.
  public function paint(id: NodeId, role: Role, st: Style, lead: String): Coat {
    return {css: lead, cls: [for (r in split(st)) r.cls].join(" ")};
  }

  // The whole table, every time — the point of a utility sheet is that it does
  // not depend on the document, so the bytes are the same beside every project
  // and a host serves one copy for all of them.
  public function units(): Array<Unit> {
    var b = new StringBuf();
    for (st in every()) {
      var r = split(st)[0];
      b.add('.${r.cls} {\n');
      for (d in kernel.emit.Skin.decls(st, "").split(";")) if (d != "") b.add('  $d;\n');
      b.add("}\n");
    }
    return [{path: "util.css", body: b.toString()}];
  }

  // A style, as the classes that carry it: one entry per set property, each
  // paired with the style that sets that property alone. `paint` reads the
  // names off this; `units` renders the declarations of the same singletons,
  // so the two cannot name different classes for one value.
  public static function split(s: Style): Array<{cls: String, st: Style}> {
    var out: Array<{cls: String, st: Style}> = [];
    switch s.bg { case Some(p): out.push({cls: 'bg-${Scale.paintName(p)}', st: {bg: Some(p)}}); case None: }
    switch s.fg { case Some(p): out.push({cls: 'fg-${Scale.paintName(p)}', st: {fg: Some(p)}}); case None: }
    switch s.border {
      case Some(b): out.push({cls: 'rule-${Scale.strokeName(b.w)}-${Scale.paintName(b.p)}', st: {border: Some(b)}});
      case None:
    }
    switch s.shadow { case Some(e): out.push({cls: 'shadow-${Scale.elevName(e)}', st: {shadow: Some(e)}}); case None: }
    switch s.measure { case Some(m): out.push({cls: 'measure-${Scale.measureName(m)}', st: {measure: Some(m)}}); case None: }
    switch s.align { case Some(a): out.push({cls: 'align-${Scale.alignName(a)}', st: {align: Some(a)}}); case None: }
    switch s.motion { case Some(m): out.push({cls: 'motion-${Scale.motionName(m)}', st: {motion: Some(m)}}); case None: }
    switch s.pad { case Some(r): out.push({cls: 'pad-${Ir.rankName(r)}', st: {pad: Some(r)}}); case None: }
    switch s.radius { case Some(r): out.push({cls: 'radius-${Scale.radiusName(r)}', st: {radius: Some(r)}}); case None: }
    switch s.step { case Some(t): out.push({cls: 'step-${Scale.stepName(t)}', st: {step: Some(t)}}); case None: }
    switch s.family { case Some(f): out.push({cls: 'family-${Scale.familyName(f)}', st: {family: Some(f)}}); case None: }
    switch s.weight { case Some(w): out.push({cls: 'weight-${Scale.weightName(w)}', st: {weight: Some(w)}}); case None: }
    switch s.track { case Some(t): out.push({cls: 'track-${Scale.trackName(t)}', st: {track: Some(t)}}); case None: }
    return out;
  }

  // Every value the scale can hold, one property at a time, in `cssOf`'s field
  // order. The member lists are `Scale`'s own, so a rank added to the algebra
  // is a rule here with no line changing.
  static function every(): Array<Style> {
    var out: Array<Style> = [];
    for (p in Scale.paints) out.push({bg: Some(p)});
    for (p in Scale.paints) out.push({fg: Some(p)});
    for (k in Scale.strokes) for (p in Scale.paints) out.push({border: Some({w: k, p: p})});
    for (e in Scale.elevs) out.push({shadow: Some(e)});
    for (m in Scale.measures) out.push({measure: Some(m)});
    for (a in Scale.aligns) out.push({align: Some(a)});
    for (m in Scale.motions) out.push({motion: Some(m)});
    for (r in Ir.ranks) out.push({pad: Some(r)});
    for (r in Scale.radii) out.push({radius: Some(r)});
    for (t in Scale.steps) out.push({step: Some(t)});
    for (f in Scale.families) out.push({family: Some(f)});
    for (w in Scale.weights) out.push({weight: Some(w)});
    for (t in Scale.tracks) out.push({track: Some(t)});
    return out;
  }
}
