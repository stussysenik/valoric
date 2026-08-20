package;

// Templates.hx — the template library index, derived.
//
// Every document under templates/ is read from disk and mounted verbatim: a
// template is listed here, and refused or accepted where it is mounted. Adding
// a template is the whole edit — no path is named in code, and the create flow
// that lists templates never has to be touched to gain a row.
//
// A template is held to the same gate a runtime mount is: it must parse clean
// through kernel.ir.Parse.parseApp (gate 1 shape + gate 2 graph). That is the
// only acceptance check, because the mount parses the JSON — byte-exact
// round-tripping through Ser is a *formatting* property (Ser re-sorts kids by
// pos and canonicalizes key order), not a validity one, and conflating the two
// would reject well-formed templates whose kids are merely unsorted. A document
// that fails the parse gate is dropped and named, so the library never ships a
// template the gate would refuse at mount time.
//
//   haxe -cp tasks -cp kernel --run Templates
//
// Writes bin/templates.json, which ui/serve.sh embeds as the `templates`
// resource. Run from the repository root; every path is relative to it.

import kernel.ir.Parse;
import kernel.ir.Ir.Parsed;

typedef Template = {id:String, name:String, doc:String};

class Templates {
	static final DIR = "templates";
	static final OUT = "bin/templates.json";

	static function main() {
		var made: Array<Template> = [];
		var pass = 0, dropped = 0;

		var names = sys.FileSystem.readDirectory(DIR).filter(n -> StringTools.endsWith(n, ".json"));
		names.sort(Reflect.compare);
		for (n in names) {
			var p = '$DIR/$n';
			var bytes = sys.io.File.getContent(p);
			switch (Parse.parseApp(bytes)) {
				case PApp(app):
					made.push({id: stem(n), name: stem(n), doc: bytes});
					pass++;
				case PRefusal(r):
					Sys.println('DROP $n: refused ${r.gate} at ${r.path}: ${r.msg}');
					dropped++;
			}
		}

		lone(made);
		var out = haxe.Json.stringify(made);
		if (!sys.FileSystem.exists("bin")) sys.FileSystem.createDirectory("bin");
		sys.io.File.saveContent(OUT, out);
		Sys.println('$OUT  ${made.length} templates  passed $pass  dropped $dropped  ${out.length} bytes');
		Sys.println('gate: parse-clean (G1 shape + G2 graph)');
		if (dropped > 0) Sys.exit(1);
	}

	// The filename without the extension: `hero`, `dashboard-lite`.
	static function stem(n: String): String {
		return n.substr(0, n.length - 5);
	}

	// Two templates answering to one id is a silent overwrite. Exit non-zero and
	// name it, the way Creations.lone does for creations.
	static function lone(made: Array<Template>): Void {
		var seen = new Map<String, Bool>();
		for (m in made) {
			if (seen.exists(m.id)) {
				Sys.println('two templates answer to ${m.id}');
				Sys.exit(1);
			}
			seen.set(m.id, true);
		}
		if (made.length == 0) {
			Sys.println('no templates under $DIR');
			Sys.exit(1);
		}
	}
}
