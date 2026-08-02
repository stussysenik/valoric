package;

// Creations.hx — the index of everything the tree can open, derived.
//
// The two places a document can already exist are kernel/corpus (authored
// documents) and kernel/golem/tape (recorded asks). Both are read from disk,
// so adding a document is the whole edit: no path is named in code, and the
// page that lists creations never has to be touched to gain a row.
//
//   haxe -cp tasks --run Creations
//
// Writes bin/creations.json, which ui/serve.sh embeds as the `creations`
// resource. Run from the repository root; every path is relative to it.
//
// The kernel is not on this tool's classpath and is not consulted: a document
// is listed here, and refused or accepted where it is mounted. The only
// document this tool drops is a taped ask that never produced one — a refused
// record carries an empty `app`, and an entry with no document is a row that
// cannot open.

using StringTools;

typedef Made = {id:String, name:String, doc:String};

class Creations {
	static final CORPUS = "kernel/corpus";
	static final TAPE = "kernel/golem/tape";
	static final OUT = "bin/creations.json";

	static function main() {
		var made:Array<Made> = [];
		var corpus = 0, tape = 0, dropped = 0;

		for (p in walk(CORPUS)) {
			var doc = sys.io.File.getContent(p);
			// `lang/` sits under the corpus and holds locale bundles, not
			// documents. It is dropped by what it is — a JSON object with no
			// `root` is not a document — rather than by its path on a list,
			// which is the same rule kernel/tests/Parity.hx keeps and would be
			// a second copy of it here.
			if (!rooted(doc)) {
				dropped++;
				continue;
			}
			made.push({id: 'corpus/${stem(p, CORPUS)}', name: stem(p, CORPUS), doc: doc});
			corpus++;
		}

		for (p in walk(TAPE)) {
			var r:Dynamic = haxe.Json.parse(sys.io.File.getContent(p));
			var doc:String = r.app == null ? "" : r.app;
			if (doc == "" || !rooted(doc)) {
				dropped++;
				continue;
			}
			var ask:String = r.ask == null ? "" : r.ask;
			// The sweep's number is the handle; the ask is the name a person
			// reads. The filename's trailing words carry hyphens and an id
			// carries none.
			var num = stem(p, TAPE).split("-")[0];
			made.push({id: 'tape/$num', name: ask == "" ? num : ask, doc: doc});
			tape++;
		}

		lone(made);
		var bytes = haxe.Json.stringify(made);
		if (!sys.FileSystem.exists("bin")) sys.FileSystem.createDirectory("bin");
		sys.io.File.saveContent(OUT, bytes);
		Sys.println('$OUT  ${made.length} creations  corpus $corpus  tape $tape  dropped $dropped  ${bytes.length} bytes');
	}

	// Every .json under a directory, nested ones included, in a stable order so
	// two runs over the same tree write the same bytes.
	static function walk(dir:String):Array<String> {
		var out = [];
		if (!sys.FileSystem.exists(dir)) return out;
		var names = sys.FileSystem.readDirectory(dir);
		names.sort(Reflect.compare);
		for (n in names) {
			var p = '$dir/$n';
			if (sys.FileSystem.isDirectory(p)) out = out.concat(walk(p));
			else if (n.endsWith(".json")) out.push(p);
		}
		return out;
	}

	// The path under its root, without the extension: `menu`, `sect/hero`.
	static function stem(path:String, root:String):String {
		return path.substr(root.length + 1, path.length - root.length - 6);
	}

	// A document is a JSON object carrying a root node. Anything else under
	// these directories is some other file that happens to end in .json.
	static function rooted(text:String):Bool {
		try {
			var o:Dynamic = haxe.Json.parse(text);
			return o != null && Reflect.field(o, "root") != null;
		} catch (_) return false;
	}

	// Two creations answering to one id is the defect kernel/tests/Emitted.hx
	// carried silently — one overwrites the other and every count still reads
	// right. Here it exits non-zero and names the id.
	static function lone(made:Array<Made>):Void {
		var seen = new Map<String, Bool>();
		for (m in made) {
			if (seen.exists(m.id)) {
				Sys.println('two creations answer to ${m.id}');
				Sys.exit(1);
			}
			seen.set(m.id, true);
		}
		if (made.length == 0) {
			Sys.println('no creations under $CORPUS or $TAPE');
			Sys.exit(1);
		}
	}
}
