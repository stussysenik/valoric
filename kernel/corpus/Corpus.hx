package kernel.corpus;

// The corpus: a fixed set of IR archetypes that name the structural claims a
// vertical makes about its parts. Loaded by the generate seam as priors — a
// proposal starts from an archetype and is customized, never written from
// scratch. Each entry is a valid IR document that passes gates 1 and 2.
//
// Archetypes are raw JSON strings, not typed data: the canonical format has
// per-node shape variance (text has `content`, button has `act`, grid has
// `cols`) that a typed array would refuse. A string sidesteps the type system
// the same way an LLM-generated document does — what ships is bytes on the
// wire, and Canonical.parse is the only gate that matters.
class Corpus {
  public static function names(): Array<String> {
    return ["restaurant", "portfolio", "shop", "blog", "landing"];
  }

  public static function load(name: String): Null<String> {
    return switch name {
      case "restaurant": restaurant();
      case "portfolio": portfolio();
      case "shop": shop();
      case "blog": blog();
      case "landing": landing();
      default: null;
    }
  }

  static function restaurant(): String
    return '{"v":0,"cells":[{"id":"booking","ty":"bool","init":false}],"edges":[],"root":{"id":"page","k":"stack","dir":"v","gap":"between-sections","kids":[{"id":"hero","k":"stack","dir":"v","gap":"group-pad","kids":[{"id":"name","k":"text","content":"Sol y Luna","role":"head","pos":"a0"},{"id":"tag","k":"text","content":"Mexican kitchen in Austin. Live music Fridays.","role":"sub","pos":"aG"},{"id":"cta","k":"button","label":"Reserve a table","act":{"a":"toggle","path":["booking"]},"pos":"aW"}],"pos":"a0"},{"id":"menu","k":"grid","cols":2,"gap":"between-groups","kids":[{"id":"taco","k":"text","content":"Tacos al pastor","role":"item","pos":"a0"},{"id":"tp","k":"text","content":"$4.50","role":"val","pos":"aG"},{"id":"marg","k":"text","content":"Margarita","role":"item","pos":"aW"},{"id":"mp","k":"text","content":"$12","role":"val","pos":"b0"},{"id":"elote","k":"text","content":"Elote","role":"item","pos":"bG"},{"id":"ep","k":"text","content":"$6","role":"val","pos":"bW"}],"pos":"aG"},{"id":"hours","k":"stack","dir":"v","gap":"inline","kids":[{"id":"ht","k":"text","content":"Hours","role":"head","pos":"a0"},{"id":"hw","k":"text","content":"Mon\u2013Thu 11a\u201310p","role":"note","pos":"aG"},{"id":"hf","k":"text","content":"Fri\u2013Sat 11a\u201312a","role":"note","pos":"aW"}],"pos":"aW"}]}}';

  static function portfolio(): String
    return '{"v":0,"cells":[],"edges":[],"root":{"id":"page","k":"stack","dir":"v","gap":"between-sections","kids":[{"id":"hero","k":"stack","dir":"v","gap":"group-pad","kids":[{"id":"name","k":"text","content":"Maya Chen","role":"head","pos":"a0"},{"id":"tag","k":"text","content":"Product designer. I build tools people keep.","role":"sub","pos":"aG"}],"pos":"a0"},{"id":"work","k":"grid","cols":2,"gap":"between-groups","kids":[{"id":"p1t","k":"text","content":"Ledger","role":"head","pos":"a0"},{"id":"p1b","k":"text","content":"A finance app for freelancers.","role":"body","pos":"aG"},{"id":"p2t","k":"text","content":"Pulse","role":"head","pos":"aW"},{"id":"p2b","k":"text","content":"Real-time ops dashboard.","role":"body","pos":"b0"},{"id":"p3t","k":"text","content":"Atlas","role":"head","pos":"bG"},{"id":"p3b","k":"text","content":"Interactive maps for cities.","role":"body","pos":"bW"}],"pos":"aG"},{"id":"about","k":"stack","dir":"v","gap":"inline","kids":[{"id":"at","k":"text","content":"About","role":"head","pos":"a0"},{"id":"ab","k":"text","content":"Eight years designing products at the intersection of data and craft. Previously at Stripe, Figma.","role":"body","pos":"aG"}],"pos":"aW"},{"id":"contact","k":"button","label":"Get in touch","act":{"a":"set","cell":"contact","to":{"b":true}},"pos":"b0"}]}}';

  static function shop(): String
    return '{"v":0,"cells":[{"id":"cart","ty":"str","init":""},{"id":"total","ty":"int","init":0}],"edges":[],"root":{"id":"page","k":"stack","dir":"v","gap":"between-sections","kids":[{"id":"hero","k":"stack","dir":"v","gap":"group-pad","kids":[{"id":"name","k":"text","content":"General Store","role":"head","pos":"a0"},{"id":"tag","k":"text","content":"Everyday goods, made well.","role":"sub","pos":"aG"}],"pos":"a0"},{"id":"products","k":"grid","cols":3,"gap":"between-groups","kids":[{"id":"mugt","k":"text","content":"Ceramic mug","role":"item","pos":"a0"},{"id":"mugp","k":"text","content":"$18","role":"val","pos":"aG"},{"id":"mugb","k":"button","label":"Add","act":{"a":"incr","cell":"total"},"pos":"aW"},{"id":"towelt","k":"text","content":"Linen towel","role":"item","pos":"b0"},{"id":"towelp","k":"text","content":"$24","role":"val","pos":"bG"},{"id":"towelb","k":"button","label":"Add","act":{"a":"incr","cell":"total"},"pos":"bW"},{"id":"soapt","k":"text","content":"Oat soap","role":"item","pos":"c0"},{"id":"soapp","k":"text","content":"$8","role":"val","pos":"cG"},{"id":"soapb","k":"button","label":"Add","act":{"a":"incr","cell":"total"},"pos":"cW"}],"pos":"aG"},{"id":"cart","k":"stack","dir":"v","gap":"inline","kids":[{"id":"ct","k":"text","content":"Cart total","role":"head","pos":"a0"},{"id":"cn","k":"text","content":"0","role":"val","pos":"aG"},{"id":"co","k":"checkout","label":"Checkout","list":"cart","pos":"aW"}],"pos":"aW"}]}}';

  static function blog(): String
    return '{"v":0,"cells":[{"id":"email","ty":"str","init":""}],"edges":[],"root":{"id":"page","k":"stack","dir":"v","gap":"between-sections","kids":[{"id":"hero","k":"stack","dir":"v","gap":"group-pad","kids":[{"id":"name","k":"text","content":"Field Notes","role":"head","pos":"a0"},{"id":"tag","k":"text","content":"Weekly essays on building software.","role":"sub","pos":"aG"}],"pos":"a0"},{"id":"posts","k":"stack","dir":"v","gap":"between-groups","kids":[{"id":"p1","k":"stack","dir":"v","gap":"inline","kids":[{"id":"p1t","k":"text","content":"Why we rebuilt the editor","role":"head","pos":"a0"},{"id":"p1d","k":"text","content":"Mar 12","role":"note","pos":"aG"},{"id":"p1b","k":"text","content":"Three years of lessons, in 2000 words.","role":"body","pos":"aW"}],"pos":"a0"},{"id":"p2","k":"stack","dir":"v","gap":"inline","kids":[{"id":"p2t","k":"text","content":"The case for small tools","role":"head","pos":"a0"},{"id":"p2d","k":"text","content":"Mar 5","role":"note","pos":"aG"},{"id":"p2b","k":"text","content":"Monoliths are a local maximum.","role":"body","pos":"aW"}],"pos":"aG"}],"pos":"aG"},{"id":"subscribe","k":"stack","dir":"v","gap":"inline","kids":[{"id":"st","k":"text","content":"Subscribe","role":"head","pos":"a0"},{"id":"si","k":"input","cell":"email","placeholder":"you@example.com","pos":"aG"},{"id":"sb","k":"button","label":"Join","act":{"a":"set","cell":"email","to":{"s":""}},"pos":"aW"}],"pos":"aW"}]}}';

  static function landing(): String
    return '{"v":0,"cells":[],"edges":[],"root":{"id":"page","k":"stack","dir":"v","gap":"between-sections","kids":[{"id":"hero","k":"stack","dir":"v","gap":"group-pad","kids":[{"id":"name","k":"text","content":"Acme","role":"head","pos":"a0"},{"id":"tag","k":"text","content":"The tool that does the work for you.","role":"sub","pos":"aG"},{"id":"cta","k":"button","label":"Get started","act":{"a":"set","cell":"started","to":{"b":true}},"pos":"aW"}],"pos":"a0"},{"id":"features","k":"grid","cols":3,"gap":"between-groups","kids":[{"id":"f1t","k":"text","content":"Fast","role":"head","pos":"a0"},{"id":"f1b","k":"text","content":"Sub-second responses.","role":"body","pos":"aG"},{"id":"f2t","k":"text","content":"Simple","role":"head","pos":"aW"},{"id":"f2b","k":"text","content":"No config, no clutter.","role":"body","pos":"b0"},{"id":"f3t","k":"text","content":"Reliable","role":"head","pos":"bG"},{"id":"f3b","k":"text","content":"99.99% uptime.","role":"body","pos":"bW"}],"pos":"aG"},{"id":"social","k":"stack","dir":"v","gap":"inline","kids":[{"id":"q","k":"text","content":"\\"This replaced three tools.\\" \u2014 Jamie, CTO","role":"note","pos":"a0"}],"pos":"aW"}]}}';
}
