package;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;
import kernel.scale.Scale.Paint;

// Authoring surface for the corpus sites. The documents are data and live in
// kernel/corpus; this tool is where they are typed, so a corpus file is valid
// by construction and canonical by the same serializer the ledger uses.
// Run: haxe -cp . -cp tasks -cp kernel --run Sites
class Sites {
  static function main() {
    write("kernel/corpus/field.json", field());
    write("kernel/corpus/brand.json", brand());
    write("kernel/corpus/cargo.json", cargo());
    write("kernel/corpus/studio.json", studio());
  }

  static function write(path: String, a: App): Void {
    var bytes = Ser.serializeApp(a);
    // The corpus is read back through the same two gates the workbench runs;
    // a document this tool could write but the kernel would refuse is a
    // defect in the tool, not a fixture to keep.
    switch Parse.parseApp(bytes) {
      case PRefusal(r): throw '$path refused: ${r.render()}';
      case PApp(_):
    }
    sys.io.File.saveContent(path, bytes);
    Sys.println('$path  ${bytes.length} bytes');
  }

  // A colour-field editorial page: three panels carrying the whole surface,
  // set against page margins, over a list of works read from a cell.
  static function field(): App {
    var work: Ty = TRec([{name: "key", ty: TStr}, {name: "note", ty: TStr}, {name: "txt", ty: TStr}]);
    return {
      v: 0,
      cells: [{id: "works", ty: TList(work), init: VList(work, [
        row("a", "Blue Red and Purple", "Colour study, three fields"),
        row("b", "Long Format", "Editorial layout for a printed run"),
        row("c", "Signal", "Identity and motion for a record label")
      ])}],
      edges: [
        {src: SField("txt"), fn: FIdStr, dst: "name", slot: SText},
        {src: SField("note"), fn: FIdStr, dst: "note", slot: SText}
      ],
      root: {
        id: "site",
        style: ({bg: Some(PPaper(Pa0)), pad: Some(Page), measure: Some(MeWide)} : Style),
        k: NStack(DV, Sections, kids([
          txt("wordmark", "Blue Red and Purple", ({fg: Some(PInk(Ik100)), step: Some(Ts4)} : Style)),
          txt("line", "A field of colour, three at a time.",
            ({fg: Some(PInk(Ik70)), step: Some(Ts1)} : Style)),
          {
            id: "fields",
            pos: "",
            style: ({} : Style),
            k: NStack(DH, Between, kids([
              panel("blue", "Blue", "First field", PBlue(Bl70)),
              panel("red", "Red", "Second field", PRed(Rd60)),
              panel("violet", "Purple", "Third field", PBlue(Bl80))
            ]))
          },
          txt("works", "Works", ({fg: Some(PInk(Ik100)), step: Some(Ts2)} : Style)),
          {
            id: "list",
            pos: "",
            style: ({} : Style),
            k: NEach("works", kids([
              {
                id: "item",
                pos: "",
                style: ({bg: Some(PPaper(Pa20)), pad: Some(GroupPad), radius: Some(RaM)} : Style),
                k: NStack(DV, Micro, kids([
                  txt("name", "", ({fg: Some(PInk(Ik100)), step: Some(Ts2)} : Style)),
                  txt("note", "", ({fg: Some(PInk(Ik70)), step: Some(Ts0)} : Style))
                ]))
              }
            ]))
          },
          txt("foot", "Built in Valoric", ({fg: Some(PInk(Ik50)), step: Some(TsM1)} : Style))
        ]))
      }
    };
  }

  // A design portfolio: NImg and NGrid shape the index, border/shadow add
  // surface, and measure/align/family/weight/track vary the typography.
  static function cargo(): App {
    return {
      v: 0,
      cells: [{id: "none", ty: TInt, init: VInt(0)}],
      edges: [],
      root: {
        id: "page",
        style: ({bg: Some(PPaper(Pa10)), pad: Some(Page), measure: Some(MeText)} : Style),
        k: NStack(DV, Sections, kids([
          {
            id: "head",
            pos: "",
            style: ({align: Some(AlCenter)} : Style),
            k: NStack(DV, Within, kids([
              txt("title", "Studio Cargo", ({family: Some(FaSerif), weight: Some(WtLight), step: Some(Ts6), fg: Some(PInk(Ik100))} : Style)),
              txt("tagline", "Design and direction", ({track: Some(TkWide), step: Some(Ts1), fg: Some(PInk(Ik70))} : Style))
            ]))
          },
          txt("lede", "Selected projects, organised as a grid of images with notes on process and material.",
            ({measure: Some(MeNarrow), align: Some(AlCenter), step: Some(Ts0), fg: Some(PInk(Ik50))} : Style)),
          {
            id: "projects",
            pos: "",
            style: ({} : Style),
            k: NGrid(C3, Between, kids([
              project("a", "https://picsum.photos/400/300?img=1", "Field Notes",
                "Material studies in colour and form"),
              project("b", "https://picsum.photos/400/300?img=2", "Signal System",
                "Identity and motion for a record label"),
              project("c", "https://picsum.photos/400/300?img=3", "Long Format",
                "Editorial layout for a printed run")
            ]))
          },
          txt("foot", "Built with Valoric", ({step: Some(TsM1), fg: Some(PInk(Ik50))} : Style))
        ]))
      }
    };
  }

  static function project(id: NodeId, src: String, title: String, note: String): ChildEntry {
    return {
      id: id,
      pos: "",
      style: ({} : Style),
      k: NStack(DV, Micro, kids([
        {
          id: '$id-img', pos: "",
          style: ({radius: Some(RaM), border: Some({w: SkThin, p: PPaper(Pa30)}), shadow: Some(ElSoft), measure: Some(MeFull)} : Style),
          k: NImg(src, title)
        },
        txt('$id-title', title, ({weight: Some(WtMed), step: Some(Ts0), fg: Some(PInk(Ik100))} : Style)),
        txt('$id-note', note, ({step: Some(TsM1), fg: Some(PInk(Ik50))} : Style))
      ]))
    };
  }

  // A personal site: type and paper carry it, no colour at all. The counter
  // case to `field` — the same grammar, the opposite surface.
  static function brand(): App {
    var proj: Ty = TRec([{name: "key", ty: TStr}, {name: "note", ty: TStr}, {name: "txt", ty: TStr}]);
    return {
      v: 0,
      cells: [{id: "proj", ty: TList(proj), init: VList(proj, [
        row("a", "Archive", "2024 — ongoing"),
        row("b", "Studio", "Commissions and collaborations"),
        row("c", "Index", "Everything else")
      ])}],
      edges: [
        {src: SField("txt"), fn: FUpper, dst: "name", slot: SText},
        {src: SField("note"), fn: FIdStr, dst: "note", slot: SText}
      ],
      root: {
        id: "site",
        style: ({bg: Some(PPaper(Pa10)), pad: Some(Page), measure: Some(MeText)} : Style),
        k: NStack(DV, Sections, kids([
          txt("who", "Studio", ({fg: Some(PInk(Ik100)), step: Some(Ts3)} : Style)),
          txt("say", "Design and software, made in one place.",
            ({fg: Some(PInk(Ik70)), step: Some(Ts1)} : Style)),
          {
            id: "index",
            pos: "",
            style: ({} : Style),
            k: NEach("proj", kids([
              {
                id: "line",
                pos: "",
                style: ({pad: Some(Within)} : Style),
                k: NStack(DH, Between, kids([
                  txt("name", "", ({fg: Some(PInk(Ik100)), step: Some(Ts0)} : Style)),
                  txt("note", "", ({fg: Some(PInk(Ik50)), step: Some(TsMono0)} : Style))
                ]))
              }
            ]))
          },
          txt("mail", "hello@studio", ({fg: Some(PInk(Ik70)), step: Some(TsMono0)} : Style))
        ]))
      }
    };
  }

  // A contemporary design studio site in the register of blueredandpurple /
  // Studio Cargo: big editorial typography, project grid, instrument-serif
  // tone, colour used as accent rather than surface. The single editorial
  // margin token makes the page read as layout rather than as chrome.
  static function studio(): App {
    return {
      v: 0,
      cells: [{id: "none", ty: TInt, init: VInt(0)}],
      edges: [],
      root: {
        id: "page",
        style: ({bg: Some(PPaper(Pa0)), pad: Some(Page), measure: Some(MeWide)} : Style),
        k: NStack(DV, Sections, kids([
          // Masthead: the name, a line of type, and the pitch.
          {
            id: "mast",
            pos: "",
            style: ({align: Some(AlCenter), pad: Some(Sections)} : Style),
            k: NStack(DV, Within, kids([
              txt("studio", "Studio", ({family: Some(FaSerif), step: Some(Ts7),
                fg: Some(PInk(Ik100)), weight: Some(WtLight), track: Some(TkTight)} : Style)),
              txt("divider", "—", ({step: Some(Ts1), fg: Some(PInk(Ik30))} : Style)),
              txt("tag", "Design, direction, and software",
                ({step: Some(Ts1), fg: Some(PInk(Ik70)), track: Some(TkWide)} : Style))
            ]))
          },
          // Lead: a centred paragraph at editorial width.
          txt("lede", "We make things that live on screens — identities that move, publications that read like spaces, and tools that feel like they belong to the people using them.",
            ({measure: Some(MeNarrow), align: Some(AlCenter), step: Some(Ts0), fg: Some(PInk(Ik50))} : Style)),
          // Project grid: three across, each with image, title and note.
          {
            id: "projects",
            pos: "",
            style: ({} : Style),
            k: NGrid(C3, Between, kids([
              card("a", "https://picsum.photos/600/450?img=64", "Field Notes",
                "Material studies in colour, type and form for a biannual publication.",
                PBlue(Bl70)),
              card("b", "https://picsum.photos/600/450?img=65", "Signal System",
                "Identity, motion and environment for an independent record label.",
                PRed(Rd60)),
              card("c", "https://picsum.photos/600/450?img=66", "Long Format",
                "Editorial design and art direction for a printed journal on slow living.",
                PAmber(Am60)),
              card("d", "https://picsum.photos/600/450?img=67", "Common Ground",
                "Wayfinding, signage and digital presence for a civic cultural centre.",
                PGreen(Gr60)),
              card("e", "https://picsum.photos/600/450?img=68", "Thread",
                "E-commerce identity and platform design for a materials atelier.",
                PBlue(Bl60)),
              card("f", "https://picsum.photos/600/450?img=69", "Assembly",
                "Conference identity, campaign and live programme for a design gathering.",
                PRed(Rd40))
            ]))
          },
          // Footer wordmark.
          txt("foot", "Studio — Valoric",
            ({align: Some(AlCenter), step: Some(TsM1), fg: Some(PInk(Ik50)), track: Some(TkWide)} : Style))
        ]))
      }
    };
  }

  static function card(id: NodeId, src: String, title: String, note: String, accent: Paint): ChildEntry {
    return {
      id: id,
      pos: "",
      style: ({} : Style),
      k: NStack(DV, Within, kids([
        {
          id: '$id-img', pos: "",
          style: ({radius: Some(RaS), border: Some({w: SkHair, p: PPaper(Pa30)}),
            shadow: Some(ElSoft), measure: Some(MeFull)} : Style),
          k: NImg(src, title)
        },
        {
          id: '$id-tag', pos: "",
          style: ({fg: Some(accent), step: Some(TsMonoM1), track: Some(TkWide)} : Style),
          k: NText("PROJECT")
        },
        txt('$id-title', title,
          ({weight: Some(WtMed), step: Some(Ts1), fg: Some(PInk(Ik100))} : Style)),
        txt('$id-note', note,
          ({step: Some(Ts0), fg: Some(PInk(Ik70)), measure: Some(MeText)} : Style))
      ]))
    };
  }

  static function panel(id: NodeId, head: String, note: String, paint: Paint): ChildEntry {
    return {
      id: id,
      pos: "",
      style: ({bg: Some(paint), pad: Some(Sections), radius: Some(RaM)} : Style),
      k: NStack(DV, Within, kids([
        txt('$id-head', head, ({fg: Some(PPaper(Pa0)), step: Some(Ts3)} : Style)),
        txt('$id-note', note, ({fg: Some(PPaper(Pa0)), step: Some(TsM1)} : Style))
      ]))
    };
  }

  static function txt(id: NodeId, content: String, st: Style): ChildEntry {
    return {id: id, pos: "", style: st, k: NText(content)};
  }

  static function row(key: String, txt: String, note: String): Val {
    var m = new Map<String, Val>();
    m.set("key", VStr(key));
    m.set("txt", VStr(txt));
    m.set("note", VStr(note));
    return VRec(m);
  }

  // Positions are the fractional order the ledger stores; authored children
  // take evenly spread ones so a later move has room on both sides.
  static function kids(es: Array<ChildEntry>): Array<ChildEntry> {
    var ps = Ir.spread(es.length);
    return [for (i in 0...es.length) {id: es[i].id, pos: ps[i], k: es[i].k, style: es[i].style}];
  }
}
