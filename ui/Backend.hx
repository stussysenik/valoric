package ui;

import kernel.canonical.*;
import kernel.ir.Ir;

#if js
import js.html.Element;
import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;
#end

// The stage's closed drawing algebra. Everything below the projection speaks
// roles, never values: a role names a decision ("this is grammar"), the Face
// Law carries the value. Only Tok, at the bottom of this module, knows a
// concrete number or colour — so a Face Law change is a token edit, never a
// source edit, and no call site can smuggle a value in.

// closed; each member resolves 1:1 to a ds/tokens.json semantic alias
// (CDot excepted — grid-dot is a standalone Face Law token, not a ramp step)
enum ColorRole {
  CDesk; CRaised; CText; CTextDim;
  CGrammar; CGrammarSoft; CAlive; CRefuseSoft;
  CDot; CHair; CRing;
}

// closed; members map to Face Law type-scale steps
enum TypeRole { TrBody; TrLabel; TrMono; }

// closed; members map to Face Law radius tokens
enum RadiusRole { RNone; RS; RM; RL; RFull; }

// Data, not closures (canon 5). A frame is inert: it can be serialized,
// diffed, golden-tested and replayed, which is why determinism is provable
// at all. Geometry is integer — no float ever enters a Valoric artifact.
enum DrawCmd {
  DRect(x: Int, y: Int, w: Int, h: Int,
        fill: Null<ColorRole>, stroke: Null<ColorRole>, radius: RadiusRole);
  DText(x: Int, y: Int, text: String, role: TypeRole, color: ColorRole);
  DLine(x1: Int, y1: Int, x2: Int, y2: Int, color: ColorRole);
  DCubic(x1: Int, y1: Int, cx1: Int, cy1: Int, cx2: Int, cy2: Int, x2: Int, y2: Int, color: ColorRole);
  DAlpha(half: Bool);
}

@:structInit class Frame {
  public var w: Int;                // viewport, device px, ints only
  public var h: Int;
  public var cmds: Array<DrawCmd>;  // painter's order

  // Canonical bytes for a frame, through the kernel's own canonical JSON —
  // the same emitter the IR is gated on. This is what makes "the projection
  // is deterministic" a diffable claim rather than a hope.
  public static function ser(f: Frame): String {
    return Canonical.serialize(json(f));
  }

  public static function json(f: Frame): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("w", new JsonInt(f.w));
    m.set("h", new JsonInt(f.h));
    m.set("cmds", new JsonArray([for (c in f.cmds) cmdJson(c)]));
    return new JsonObject(m);
  }

  static function cmdJson(c: DrawCmd): JsonValue {
    var m = new Map<String, JsonValue>();
    switch c {
      case DRect(x, y, w, h, fill, stroke, radius):
        m.set("c", new JsonString("rect"));
        m.set("x", new JsonInt(x));
        m.set("y", new JsonInt(y));
        m.set("w", new JsonInt(w));
        m.set("h", new JsonInt(h));
        m.set("fill", fill == null ? new JsonNull() : new JsonString(Tok.colorName(fill)));
        m.set("stroke", stroke == null ? new JsonNull() : new JsonString(Tok.colorName(stroke)));
        m.set("r", new JsonString(Tok.radiusName(radius)));
      case DText(x, y, text, role, color):
        m.set("c", new JsonString("text"));
        m.set("x", new JsonInt(x));
        m.set("y", new JsonInt(y));
        m.set("s", new JsonString(text));
        m.set("t", new JsonString(Tok.typeName(role)));
        m.set("fill", new JsonString(Tok.colorName(color)));
      case DLine(x1, y1, x2, y2, color):
        m.set("c", new JsonString("line"));
        m.set("x1", new JsonInt(x1));
        m.set("y1", new JsonInt(y1));
        m.set("x2", new JsonInt(x2));
        m.set("y2", new JsonInt(y2));
        m.set("stroke", new JsonString(Tok.colorName(color)));
      case DCubic(x1, y1, cx1, cy1, cx2, cy2, x2, y2, color):
        m.set("c", new JsonString("cubic"));
        m.set("x1", new JsonInt(x1));
        m.set("y1", new JsonInt(y1));
        m.set("cx1", new JsonInt(cx1));
        m.set("cy1", new JsonInt(cy1));
        m.set("cx2", new JsonInt(cx2));
        m.set("cy2", new JsonInt(cy2));
        m.set("x2", new JsonInt(x2));
        m.set("y2", new JsonInt(y2));
        m.set("stroke", new JsonString(Tok.colorName(color)));
      case DAlpha(half):
        m.set("c", new JsonString("alpha"));
        m.set("half", new JsonBool(half));
    }
    return new JsonObject(m);
  }
}

typedef Measure = String->TypeRole->Int;   // text advance, px int

// closed v0; WebGL/WebGPU/native are future members. The decade-long bet of
// canon 13 is that this enum grows and nothing else does.
enum BackendKind { BkCanvas2d; }

@:structInit class Backend {
  public var kind: BackendKind;
  public var resize: Int->Int->Void;
  public var submit: Frame->?Frame->Void;   // one whole frame, at most once per
                                    // animation frame (frame loop, canon 19)
  public var measure: Measure;

  // The registry: the single construction point. Adding a backend adds one
  // branch here and touches nothing else in the codebase — proven by the
  // closed-extension check in ui/verify_canvas.sh, which patches a dummy
  // member into this enum and recompiles Project and Shell untouched.
  #if js
  public static function make(kind: BackendKind, mount: Element): Backend {
    return switch kind {
      case BkCanvas2d: canvas2d(mount);
    }
  }

  static function canvas2d(mount: Element): Backend {
    var cv: CanvasElement = cast mount;
    var ctx: CanvasRenderingContext2D = cv.getContext2d();

    var measure: Measure = function(s: String, role: TypeRole): Int {
      ctx.font = Tok.font(role);
      return Math.round(ctx.measureText(s).width);
    };

    return {
      kind: BkCanvas2d,
      // Device pixels are the backend's problem, never the projection's: the
      // frame speaks layout px and the transform absorbs the display ratio.
      resize: function(w: Int, h: Int) {
        var dpr = js.Browser.window.devicePixelRatio;
        cv.width = Math.round(w * dpr);
        cv.height = Math.round(h * dpr);
        ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      },
      submit: function(f: Frame, ?overlay: Frame) {
        ctx.clearRect(0, 0, f.w, f.h);
        for (c in f.cmds) draw(ctx, c);
        if (overlay != null) for (c in overlay.cmds) draw(ctx, c);
      },
      measure: measure
    };
  }

  static function draw(ctx: CanvasRenderingContext2D, c: DrawCmd): Void {
    switch c {
      case DRect(x, y, w, h, fill, stroke, radius):
        var r = Tok.radius(radius);
        path(ctx, x, y, w, h, r);
        if (fill != null) {
          ctx.fillStyle = Tok.color(fill);
          ctx.fill();
        }
        if (stroke != null) {
          ctx.strokeStyle = Tok.color(stroke);
          ctx.lineWidth = 1;
          ctx.stroke();
        }
      case DText(x, y, text, role, color):
        ctx.font = Tok.font(role);
        ctx.textBaseline = "alphabetic";
        ctx.fillStyle = Tok.color(color);
        ctx.fillText(text, x, y);
      case DLine(x1, y1, x2, y2, color):
        ctx.beginPath();
        ctx.moveTo(x1, y1);
        ctx.lineTo(x2, y2);
        ctx.strokeStyle = Tok.color(color);
        ctx.lineWidth = 1;
        ctx.stroke();
      case DCubic(x1, y1, cx1, cy1, cx2, cy2, x2, y2, color):
        ctx.beginPath();
        ctx.moveTo(x1, y1);
        ctx.bezierCurveTo(cx1, cy1, cx2, cy2, x2, y2);
        ctx.strokeStyle = Tok.color(color);
        ctx.lineWidth = 1;
        ctx.stroke();
      case DAlpha(half):
        ctx.globalAlpha = half ? 0.5 : 1.0;
    }
  }

  // Rounded rectangle by hand: roundRect() is not in every engine yet, and a
  // frame that draws differently per browser is not a frame.
  static function path(ctx: CanvasRenderingContext2D, x: Int, y: Int, w: Int, h: Int, r: Int): Void {
    var m = Std.int(Math.min(r, Std.int(Math.min(w, h) / 2)));
    ctx.beginPath();
    ctx.moveTo(x + m, y);
    ctx.lineTo(x + w - m, y);
    ctx.quadraticCurveTo(x + w, y, x + w, y + m);
    ctx.lineTo(x + w, y + h - m);
    ctx.quadraticCurveTo(x + w, y + h, x + w - m, y + h);
    ctx.lineTo(x + m, y + h);
    ctx.quadraticCurveTo(x, y + h, x, y + h - m);
    ctx.lineTo(x, y + m);
    ctx.quadraticCurveTo(x, y, x + m, y);
    ctx.closePath();
  }
  #end
}

// The token-loading module: the one place in the UI where a concrete value
// exists, and it is read from ds/tokens.json (embedded with --resource), so
// the Face Law is the single source and ds/lint.sh can gate everything else
// mechanically.
class Tok {
  static var d: Dynamic = null;

  static function data(): Dynamic {
    if (d == null) d = haxe.Json.parse(haxe.Resource.getString("tokens"));
    return d;
  }

  // role -> the Face Law name it stands for. Named separately from the value
  // lookup so a frame can be serialized by role on targets with no DOM.
  public static function colorName(c: ColorRole): String {
    return switch c {
      case CDesk: "surface-desk";
      case CRaised: "surface-raised";
      case CText: "text-primary";
      case CTextDim: "text-secondary";
      case CGrammar: "grammar";
      case CGrammarSoft: "grammar-soft";
      case CAlive: "alive";
      case CRefuseSoft: "refusal-soft";
      case CDot: "grid-dot";
      case CHair: "hairline";
      case CRing: "focus";
    }
  }

  public static function typeName(t: TypeRole): String {
    return switch t {
      case TrBody: "0";
      case TrLabel: "_1";
      case TrMono: "mono_1";
    }
  }

  public static function radiusName(r: RadiusRole): String {
    return switch r {
      case RNone: "none";
      case RS: "s";
      case RM: "m";
      case RL: "l";
      case RFull: "full";
    }
  }

  // grid-dot is the one role whose token is top-level rather than a semantic
  // alias, because it is a standalone Face Law colour and not a ramp step.
  public static function color(c: ColorRole): String {
    var name = colorName(c);
    if (c == CDot) return Reflect.field(data(), "grid-dot");
    var ramp: String = Reflect.field(Reflect.field(data(), "semantic"), name);
    var cut = ramp.lastIndexOf("-");
    var fam = ramp.substr(0, cut);
    var step = ramp.substr(cut + 1);
    return Reflect.field(Reflect.field(data(), fam), step);
  }

  public static function radius(r: RadiusRole): Int {
    if (r == RNone) return 0;
    return Reflect.field(Reflect.field(data(), "radius"), radiusName(r));
  }

  // The hairline's physical width, in device px. A `.cmd` control is border-box,
  // so a declared box must clear the hairline on both sides — the width
  // estimates the chrome reads this token for, never a literal 1.
  public static function hairline(): Int {
    return Std.int(Reflect.field(Reflect.field(data(), "hairline"), "w"));
  }

  static function step(t: TypeRole): Dynamic {
    return Reflect.field(Reflect.field(Reflect.field(data(), "type"), "scale"), typeName(t));
  }

  public static function size(t: TypeRole): Int {
    return Math.round(Reflect.field(step(t), "s"));
  }

  public static function line(t: TypeRole): Int {
    return Math.round(Reflect.field(step(t), "l"));
  }

  // Same fallback law as the emitted CSS: name the Face Law family, then the
  // generic category, so a machine without Plex still draws the right kind of
  // letterform instead of the browser's default serif.
  public static function font(t: TypeRole): String {
    var s = step(t);
    var w = Reflect.field(s, "w");
    var mono = t == TrMono;
    var fam: String = Reflect.field(Reflect.field(data(), "type"), mono ? "mono" : "sans");
    var back = mono ? "ui-monospace, Menlo, monospace" : "ui-sans-serif, system-ui, sans-serif";
    return '$w ${Reflect.field(s, "s")}px/${Reflect.field(s, "l")}px "$fam", $back';
  }

  // The IR's own space ranks are the Face Law's space keys — one lattice
  // shared by the grammar and the face, so a gap in the document resolves to
  // a token with no translation table in between.
  public static function space(r: SpaceRank): Int {
    return Reflect.field(Reflect.field(data(), "space"), Ir.rankName(r));
  }

  public static function unit(): Int {
    return Reflect.field(Reflect.field(data(), "space"), "unit");
  }

  public static function wb(key: String): Int {
    return Reflect.field(Reflect.field(data(), "workbench"), key);
  }

  public static function dock(key: String): Int {
    return Reflect.field(Reflect.field(Reflect.field(data(), "workbench"), "side-dock"), key);
  }

  // "default" and "icon-only": the two rail heights. The CSS carries the same
  // two values as emitted variables, so the shell measures the served rail
  // against this lookup rather than trusting the stylesheet.
  public static function rail(key: String): Int {
    return Reflect.field(Reflect.field(Reflect.field(data(), "workbench"), "rail"), key);
  }

  // workbench.page.{design,logic,motion}.{toolbar,panel1,panel2}: the chrome
  // sizes a page owns. The page key is the page's own lowercased name, so a
  // page added to the enum carries no second naming table.
  public static function page(name: String, key: String): Int {
    var p = Reflect.field(Reflect.field(data(), "workbench"), "page");
    return Reflect.field(Reflect.field(p, name), key);
  }

	public static function bezelBand(): Int {
		return Reflect.field(Reflect.field(Reflect.field(data(), "workbench"), "bezel"), "band");
	}

	public static function bezelRadius(frame: String): Int {
		var bezel = Reflect.field(Reflect.field(data(), "workbench"), "bezel");
		return Reflect.field(Reflect.field(bezel, frame), "radius");
	}

	public static function gutter(): Int {
		return Reflect.field(Reflect.field(data(), "workbench"), "gutter");
	}

	public static function timeline(key: String): Int {
		return Reflect.field(Reflect.field(Reflect.field(data(), "workbench"), "timeline"), key);
	}

	// The margin scale is ratios of the base spacing unit (D40): the page edge
	// takes three, a panel's inner gutter one. The derivation belongs to
	// ds/Emit.hx as workbench.margin.* tokens; until they are emitted this is
	// the consuming side of that contract, computed where it is spent.
	public static function margin(key: String): Int {
		return unit() * (switch key { case "page": 3; case "panel": 1; case _: 0; });
	}

	// Every key this module can ask for, so a test can prove the whole role set
	// resolves rather than spot-checking the roles a fixture happens to use.
  public static final colors: Array<ColorRole> = [
    CDesk, CRaised, CText, CTextDim, CGrammar, CGrammarSoft,
    CAlive, CRefuseSoft, CDot, CHair, CRing
  ];
  public static final types: Array<TypeRole> = [TrBody, TrLabel, TrMono];
  public static final radii: Array<RadiusRole> = [RNone, RS, RM, RL, RFull];
}
