// Pin.hx — upstream sources, pinned by manifest instead of vendored by bytes.
//
// `reference/PINS.json` is the pin: repo, ref, resolved sha, the sparse paths
// worth reading, and why they are the ones. The working trees under
// `reference/<name>/` are cache — gitignored, deletable, re-derivable — so this
// repository never carries a second copy of a framework upstream already owns.
//
//   haxe -cp tasks --run Pin            fetch every missing pin, record its sha
//   haxe -cp tasks --run Pin --check    exit 1 when a pin is absent or moved
//
// Mechanism: a partial clone (`--filter=blob:none`) with sparse-checkout, so git
// transfers only the blobs inside `paths` at one commit. A framework repository
// is ~1 GB in full; the pinned slice of five is ~50 MB. The first fetch resolves
// `ref` to a sha and writes it back into the manifest, which is what makes a
// later fetch reproducible rather than "whatever main says today".
//
// Run from the repository root; every path is relative to it.

import sys.FileSystem;
import sys.io.File;

typedef Src = {
	name:String, // directory under reference/, and the grep handle
	repo:String,
	ref:String, // branch or tag — how to find the commit the first time
	sha:String, // the pin itself; empty until the first fetch resolves it
	paths:Array<String>, // sparse-checkout set, no cone mode
	why:String // spec-impact line, READINGS convention
};

class Pin {
	static final MANIFEST = "reference/PINS.json";

	static function main() {
		final check = Sys.args().indexOf("--check") >= 0;
		final pins:Array<Src> = haxe.Json.parse(File.getContent(MANIFEST)).pins;
		var bad = 0, fetched = 0;

		for (p in pins) {
			final dir = 'reference/${p.name}';
			final at = FileSystem.exists('$dir/.git') ? head(dir) : null;

			if (at != null && (p.sha == "" || at == p.sha)) {
				Sys.println('${pad(p.name)} ${at.substr(0, 7)}  ${size(dir)}');
				if (p.sha == "")
					p.sha = at; // first sight of a pin fetched by ref: record it
				continue;
			}
			if (check) {
				Sys.println('${pad(p.name)} ${at == null ? "absent" : "moved from " + p.sha.substr(0, 7)}');
				bad++;
				continue;
			}
			fetch(p, dir);
			p.sha = head(dir);
			fetched++;
			Sys.println('${pad(p.name)} ${p.sha.substr(0, 7)}  ${size(dir)}  fetched');
		}

		if (check) {
			Sys.println(bad == 0 ? "pins: all present, none moved" : '$bad pin(s) off manifest — haxe -cp tasks --run Pin');
			Sys.exit(bad == 0 ? 0 : 1);
		}
		write(pins); // idempotent: the writer is deterministic, so a no-op run is a no-op diff
	}

	// A partial, shallow, sparse clone built from plumbing rather than `git
	// clone`, because clone has no way to sparsify before the first checkout.
	static function fetch(p:Src, dir:String) {
		run(["init", "-q", dir]);
		git(dir, ["remote", "add", "origin", p.repo]);
		git(dir, ["sparse-checkout", "set", "--no-cone"].concat(p.paths));
		final at = p.sha != "" ? p.sha : p.ref;
		git(dir, ["fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", at]);
		git(dir, ["checkout", "-q", "FETCH_HEAD"]);
	}

	static function head(dir:String):Null<String> {
		final r = out(["-C", dir, "rev-parse", "HEAD"]);
		return r == null ? null : r;
	}

	static function size(dir:String):String {
		final r = out(["-c", 'du -sh $dir 2>/dev/null | cut -f1'], "sh");
		return r == null ? "?" : r;
	}

	static function pad(s:String):String {
		return s + [for (_ in s.length...10) " "].join("");
	}

	static function git(dir:String, args:Array<String>) {
		run(["-C", dir].concat(args));
	}

	static function run(args:Array<String>, cmd = "git") {
		if (Sys.command(cmd, args) != 0)
			throw '$cmd ${args.join(" ")} failed';
	}

	static function out(args:Array<String>, cmd = "git"):Null<String> {
		final p = new sys.io.Process(cmd, args);
		final s = p.stdout.readAll().toString();
		final code = p.exitCode();
		p.close();
		return code == 0 ? StringTools.trim(s) : null;
	}

	// Fixed field order, two-space indent — the manifest is hand-edited as often
	// as it is written back, so a rewrite must not reorder or reflow it.
	static function write(pins:Array<Src>) {
		final b = new StringBuf();
		b.add("{\n  \"pins\": [\n");
		for (i in 0...pins.length) {
			final p = pins[i];
			b.add("    {\n");
			b.add('      "name": ${q(p.name)},\n');
			b.add('      "repo": ${q(p.repo)},\n');
			b.add('      "ref": ${q(p.ref)},\n');
			b.add('      "sha": ${q(p.sha)},\n');
			b.add("      \"paths\": [\n");
			b.add([for (s in p.paths) '        ${q(s)}'].join(",\n"));
			b.add("\n      ],\n");
			b.add('      "why": ${q(p.why)}\n');
			b.add(i == pins.length - 1 ? "    }\n" : "    },\n");
		}
		b.add("  ]\n}\n");
		File.saveContent(MANIFEST, b.toString());
	}

	static function q(s:String):String
		return haxe.Json.stringify(s);
}
