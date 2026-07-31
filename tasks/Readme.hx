// Readme.hx — the rundown, derived. One tool, three renderings.
//
// Regions between `<!-- gen:NAME -->` and `<!-- /gen:NAME -->` in README.md are
// replaced from tasks/state.json, the tasks.md checkboxes, DOCS/DECISIONS.md,
// tasks/session.log and git. Prose outside the markers is never touched, so no
// figure in the rundown is authored by hand and the file cannot drift from the
// factory: the only write-points are the records the loop already maintains.
//
//   haxe -cp tasks --run Readme            regenerate README.md
//   haxe -cp tasks --run Readme --check    exit 1 when a regeneration would change it
//   haxe -cp tasks --run Readme board      the three-horizon board on stdout
//
// Run from the repository root; every path is relative to it.

using StringTools;

typedef Count = {done:Int, total:Int};

class Readme {
	// Wave order. A change absent here is unscheduled and reported as horizon.
	static final WAVES:Array<{n:Int, cs:Array<String>}> = [
		{n: 1, cs: ["face", "ledger"]},
		{n: 2, cs: ["kernel"]},
		{n: 3, cs: ["canvas"]},
		{n: 4, cs: ["workspace", "editor", "scale"]},
		{n: 5, cs: ["ship"]},
	];

	// Proposal written, no tasks.md — a student session cannot pick work from these.
	static final HORIZON = ["data", "studio", "golem"];

	// Superseded; retained only for assets still being carried out of them.
	static final DEAD = ["edit" => "superseded by `editor` (D27)"];

	static final WHAT = [
		"face" => "the look — tokens, emitter, lint",
		"ledger" => "the book that remembers — canonical format, append-only store, version DAG",
		"kernel" => "the brain that proves — IR types, parser, repair, evaluator",
		"canvas" => "where the app is seen — spatial render, backend seam",
		"workspace" => "the workbench — Resolve page model, device frames, logic graph",
		"editor" => "direct manipulation — property-grain ops, selection, undo",
		"scale" => "taste as a type — typed scale into the IR",
		"ship" => "sync, one-click deploy, the paid tier",
		"data" => "collections in the algebra — the aggregate type",
		"studio" => "many projects — project store, per-project preview",
		"golem" => "the proposer seam — provider as a registry entry",
		"edit" => "direct manipulation, Nim-era",
	];

	static function main() {
		final args = Sys.args();
		final mode = args.length > 0 ? args[0] : "write";
		switch mode {
			case "board":
				board();
			case "--check":
				Sys.exit(sync(true));
			default:
				Sys.exit(sync(false));
		}
	}

	// ── records ────────────────────────────────────────────────────────────

	static function state():Dynamic
		return haxe.Json.parse(sys.io.File.getContent("tasks/state.json"));

	static function git(args:Array<String>):String {
		final p = new sys.io.Process("git", args);
		final out = p.stdout.readAll().toString();
		p.close();
		return out.trim();
	}

	static function changes():Array<String> {
		final out = [
			for (d in sys.FileSystem.readDirectory("openspec/changes"))
				if (d != "archive" && sys.FileSystem.isDirectory('openspec/changes/$d')) d
		];
		out.sort(cmp);
		return out;
	}

	static function archived():Array<String> {
		if (!sys.FileSystem.exists("openspec/changes/archive")) return [];
		final out = sys.FileSystem.readDirectory("openspec/changes/archive");
		out.sort(cmp);
		return out;
	}

	// Law 6: [x] is verified-and-wired, so the checkbox is the only progress source.
	static function tasksOf(c:String):Count {
		final f = 'openspec/changes/$c/tasks.md';
		if (!sys.FileSystem.exists(f)) return {done: 0, total: 0};
		var done = 0, total = 0;
		for (l in sys.io.File.getContent(f).split("\n")) {
			final t = l.ltrim();
			if (t.startsWith("- [")) {
				total++;
				if (t.startsWith("- [x]")) done++;
			}
		}
		return {done: done, total: total};
	}

	// The two headline numbers, derived from the same checkboxes the bars read
	// — a ticked task moves them the moment it is ticked. What is not
	// implementable is data rather than arithmetic: a superseded change, a
	// change no one has approved, and the tasks only the user can close, each
	// named in state.json and subtracted here.
	static function tally(st:Dynamic):{done:Int, open:Int} {
		final acc = st.accounting;
		final skip = new Map<String, Bool>();
		for (c in DEAD.keys()) skip.set(c, true);
		if (acc != null && acc.not_approved != null)
			for (f in Reflect.fields(acc.not_approved)) skip.set(f, true);

		var done = 0, open = 0;
		for (c in archived().concat(changes())) {
			if (skip.exists(c)) continue;
			final t = tasksOf(c);
			done += t.done;
			open += t.total - t.done;
		}
		if (acc != null && acc.user_owned_open != null)
			for (f in Reflect.fields(acc.user_owned_open))
				open -= Std.parseInt(Std.string(Reflect.field(acc.user_owned_open, f)));
		return {done: done, open: open};
	}

	// ── text ───────────────────────────────────────────────────────────────

	static function cmp(a:String, b:String):Int
		return a < b ? -1 : (a > b ? 1 : 0);

	static function flat(s:String):String
		return ~/\s+/g.replace(s, " ").trim();

	static function clip(s:String, n:Int):String {
		final t = flat(s);
		return t.length <= n ? t : t.substr(0, n - 1).rtrim() + "…";
	}

	// First clause only — up to an em dash, a semicolon or a full stop.
	static function head(s:String, n:Int):String {
		final t = flat(s);
		var cut = t.length;
		for (mark in [" — ", "; ", ". "]) {
			// Search past a short lead: a clause of a few characters is a label
			// the record put in front of its sentence, not the sentence.
			final i = t.indexOf(mark, 24);
			if (i > 0 && i < cut) cut = i;
		}
		return clip(t.substr(0, cut), n);
	}

	// A pipe inside a cell would open a column that was never declared.
	static function cell(s:String):String
		return flat(s).replace("|", "\\|");

	static function comma(n:Int):String {
		var s = Std.string(n), out = "";
		while (s.length > 3) {
			out = "," + s.substr(s.length - 3) + out;
			s = s.substr(0, s.length - 3);
		}
		return s + out;
	}

	static function bar(done:Int, total:Int, width = 12):String {
		if (total == 0) return "".rpad("·", width);
		final filled = Math.round(width * done / total);
		return "".rpad("█", filled) + "".rpad("░", width - filled);
	}

	static function pct(a:Int, b:Int):String
		return b == 0 ? "—" : Math.round(100 * a / b) + "%";

	// ── blocks ─────────────────────────────────────────────────────────────

	static function pulse(st:Dynamic):String {
		final t = tally(st);
		final open = t.open;
		final done = t.done;
		final gates = st.gates;
		final names = gates == null ? [] : Reflect.fields(gates);
		var passing = 0;
		for (k in names)
			if (Std.string(Reflect.field(gates, k)).startsWith("passed")) passing++;
		final blocked = st.blocked == true;
		return [
			"| | |",
			"|---|---|",
			'| Wave | **${st.wave} of 5** |',
			'| Tasks | **$done done · $open open** (${pct(done, done + open)} of implementable) |',
			'| Gates | **$passing of ${names.length} passing** — `verify.sh` cumulative |',
			'| State recorded | ${st.updated} |',
			'| Blocked | ${blocked ? "**yes** — see next actions" : "no"} |',
		].join("\n");
	}

	// Git-derived, and therefore the one block that names the commit carrying
	// it. Kept apart from the record-derived table above so that table stays
	// gated: a volatile value must never take honest numbers out of the check.
	static function repo(_):String
		return '**${git(["rev-list", "--count", "HEAD"])} commits** on `${git(["rev-parse", "--abbrev-ref", "HEAD"])}` · '
			+ 'HEAD `${cell(git(["log", "-1", "--format=%h %s"]))}` · '
			+ git(["log", "-1", "--format=%cd", "--date=format:%Y-%m-%d %H:%M"]);

	static function progress(st:Dynamic):String {
		final all = changes();
		final seen = new Map<String, Bool>();
		final rows = ["| Wave | Change | What it is | Progress | Tasks |", "|---|---|---|---|---|"];
		for (w in WAVES)
			for (c in w.cs) {
				if (all.indexOf(c) < 0) continue;
				seen.set(c, true);
				final t = tasksOf(c);
				final mark = t.total > 0 && t.done == t.total ? "✓ " : (t.done > 0 ? "→ " : "");
				rows.push('| ${w.n} | $mark`$c` | ${WHAT.exists(c) ? WHAT.get(c) : ""} | `${bar(t.done, t.total)}` | ${t.done}/${t.total} |');
			}
		for (c in HORIZON) {
			if (all.indexOf(c) < 0) continue;
			seen.set(c, true);
			final t = tasksOf(c);
			rows.push('| — | `$c` | ${WHAT.exists(c) ? WHAT.get(c) : ""} | `${bar(t.done, t.total)}` | ${t.total > 0 ? t.done + "/" + t.total : "proposal only"} |');
		}
		for (c in all) {
			if (seen.exists(c)) continue;
			final t = tasksOf(c);
			final note = DEAD.exists(c) ? DEAD.get(c) : '${t.done}/${t.total}';
			rows.push('| — | `$c` | ${WHAT.exists(c) ? WHAT.get(c) : ""} | `${bar(t.done, t.total)}` | $note |');
		}
		final arch = archived();
		if (arch.length > 0)
			rows.push('| — | archived | ${[for (a in arch) "`" + a + "`"].join(", ")} | `${bar(1, 1)}` | — |');
		return rows.join("\n");
	}

	static function gates(st:Dynamic):String {
		final g = st.gates;
		final names = g == null ? [] : Reflect.fields(g);
		names.sort(cmp);
		final open = [for (k in names) if (!Std.string(Reflect.field(g, k)).startsWith("passed")) k];
		final out = [
			'**${names.length - open.length} passing · ${open.length} open or informational.**',
			"",
			"Gates print what they did not prove; a gate is never restated as fresh without being re-run.",
			"",
		];
		if (open.length > 0) {
			out.push("| Gate | State |");
			out.push("|---|---|");
			for (k in open)
				out.push('| `$k` | ${cell(clip(Reflect.field(g, k), 150))} |');
			out.push("");
		}
		out.push("<details><summary>All gate results</summary>");
		out.push("");
		out.push("| Gate | Result |");
		out.push("|---|---|");
		for (k in names)
			out.push('| `$k` | ${cell(clip(Reflect.field(g, k), 160))} |');
		out.push("");
		out.push("</details>");
		return out.join("\n");
	}

	static final ROLE = ~/^\d+\s+(STUDENT|TEACHER|USER)\s+—\s*/;
	static final PARK = ~/^(DEVICE|REVIEW|DECIDE|SCHOLAR|USER)\s+—\s*/;
	static final USERQ = ~/^\d*\s*USER/;

	// A parked item is filed by SITTING — the one occasion that can close it —
	// never by the change it came from. Closed registry; a sitting is added by
	// decision, like a script name.
	static final SITS = ["DEVICE", "REVIEW", "DECIDE", "SCHOLAR"];

	static function sit(s:String):String {
		final t = s.trim();
		for (k in SITS)
			if (StringTools.startsWith(t, k + " —")) return k;
		return "DECIDE";
	}

	static function next(st:Dynamic):String {
		final items:Array<String> = st.next == null ? [] : st.next;
		if (items.length == 0) return "_No queued action._";
		return [
			for (i in 0...items.length) {
				final n = items[i].trim();
				final who = USERQ.match(n) ? "USER" : "FACTORY";
				'${i + 1}. **$who** — ${cell(clip(ROLE.replace(n, ""), 320))}';
			}
		].join("\n");
	}

	static function parked(st:Dynamic):String {
		final items:Array<String> = st.parked == null ? [] : st.parked;
		if (items.length == 0) return "_Nothing parked._";
		return [for (p in items) "- " + clip(PARK.replace(p.trim(), ""), 260)].join("\n");
	}

	static final ORDER = ["agreed", "contested", "superseded", "proposed"];
	static final DROW = ~/^\|\s*D[0-9]+\s*\|/;

	static function decisions(_):String {
		final src = sys.io.File.getContent("DOCS/DECISIONS.md");
		final tally = new Map<String, Int>();
		final rows = ["| # | Decision | Status |", "|---|---|---|"];
		for (line in src.split("\n")) {
			if (!DROW.match(line)) continue;
			// The row leads with its own pipe, so the first field is empty: the
			// identifier is c[1] and the status the third declared column.
			final c = [for (x in line.trim().split("|")) x.trim()];
			if (c.length < 4) continue;
			final status = c[3].toLowerCase();
			var found = "proposed", at = status.length;
			for (w in ORDER) {
				final i = status.indexOf(w);
				if (i >= 0 && i < at) { at = i; found = w; }
			}
			tally.set(found, (tally.exists(found) ? tally.get(found) : 0) + 1);
			rows.push('| ${c[1]} | ${cell(head(c[2], 92))} | $found |');
		}
		final summary = [for (w in ORDER) if (tally.exists(w)) '**${tally.get(w)}** $w'].join(" · ");
		return summary + "\n\n" + rows.join("\n");
	}

	static function log(_):String {
		if (!sys.FileSystem.exists("tasks/session.log")) return "_No sessions recorded._";
		final lines = [for (l in sys.io.File.getContent("tasks/session.log").split("\n")) if (l.trim() != "") l];
		final out = ["| When | Role | Unit |", "|---|---|---|"];
		var i = lines.length - 1;
		final stop = lines.length - 10 < 0 ? 0 : lines.length - 10;
		while (i >= stop) {
			final p = ~/\s+/g.split(lines[i].trim());
			final when = p.length > 0 ? p[0].substr(0, 16).replace("T", " ") : "—";
			final role = p.length > 1 ? p[1].charAt(0) + p[1].substr(1).toLowerCase() : "—";
			final rest = p.length > 2 ? p.slice(2).join(" ") : "";
			out.push('| $when | $role | ${cell(head(rest, 120))} |');
			i--;
		}
		return out.join("\n");
	}

	static function code(_):String {
		final buckets = new Map<String, Int>();
		for (f in git(["ls-files", "*.hx"]).split("\n")) {
			if (f.trim() == "" || !sys.FileSystem.exists(f)) continue;
			final n = sys.io.File.getContent(f).split("\n").length;
			final top = f.split("/")[0];
			final key = f.indexOf("/tests/") >= 0 ? '$top/tests' : top;
			buckets.set(key, (buckets.exists(key) ? buckets.get(key) : 0) + n);
		}
		final keys = [for (k in buckets.keys()) k];
		keys.sort(cmp);
		final rows = ["| Tree | Haxe lines |", "|---|---|"];
		var sum = 0;
		for (k in keys) {
			rows.push('| `$k/` | ${comma(buckets.get(k))} |');
			sum += buckets.get(k);
		}
		rows.push('| **total** | **${comma(sum)}** |');
		return rows.join("\n");
	}

	// ── splice ─────────────────────────────────────────────────────────────

	// `vol` marks a block whose value moves when the file itself is committed —
	// the commit count and HEAD name the very commit carrying the block. Such a
	// block is always regenerated but never gated: a staleness check over it
	// could not be satisfied by any tree, and an unsatisfiable gate is a
	// defective gate. Every record-derived number below it is gated.
	static function blocks(st:Dynamic):Array<{name:String, body:String, vol:Bool}>
		return [
			{name: "pulse", body: pulse(st), vol: false},
			{name: "repo", body: repo(st), vol: true},
			{name: "progress", body: progress(st), vol: false},
			{name: "gates", body: gates(st), vol: false},
			{name: "next", body: next(st), vol: false},
			{name: "parked", body: parked(st), vol: false},
			{name: "decisions", body: decisions(st), vol: false},
			{name: "log", body: log(st), vol: false},
			{name: "code", body: code(st), vol: false},
		];

	static function splice(doc:String, name:String, body:String):String {
		final open = '<!-- gen:$name -->';
		final close = '<!-- /gen:$name -->';
		final a = doc.indexOf(open);
		final b = doc.indexOf(close);
		if (a < 0 || b < a) {
			Sys.stderr().writeString('readme: block $name missing from README.md\n');
			return doc;
		}
		return doc.substr(0, a + open.length) + "\n" + body + "\n" + doc.substr(b);
	}

	static function sync(check:Bool):Int {
		final old = sys.io.File.getContent("README.md");
		var doc = old;
		final st = state();
		for (b in blocks(st))
			if (!(check && b.vol)) doc = splice(doc, b.name, b.body);
		if (doc == old) {
			Sys.println("README.md current");
			return 0;
		}
		if (check) {
			Sys.stderr().writeString("README.md is stale — run: haxe -cp tasks --run Readme\n");
			return 1;
		}
		sys.io.File.saveContent("README.md", doc);
		Sys.println("README.md regenerated");
		return 0;
	}

	// ── board ──────────────────────────────────────────────────────────────
	// The same derivation as the README blocks, rendered for a terminal. Two
	// renderings of one value; a wave list written twice would be a wave list
	// that drifts.

	static function board() {
		final st = state();
		final all = changes();
		if (sys.FileSystem.exists("tasks/tandem.md")) {
			final lines = sys.io.File.getContent("tasks/tandem.md").split("\n");
			var i = 0;
			while (i < lines.length && !lines[i].startsWith("| **")) i++;
			Sys.println("━━ TANDEM ━━");
			while (i < lines.length && lines[i].startsWith("|")) {
				Sys.println("  " + lines[i]);
				i++;
			}
		}
		Sys.println("━━ BUILT ━━");
		for (a in archived())
			Sys.println('  ✓ $a — archived');
		for (c in all) {
			final t = tasksOf(c);
			if (t.total > 0 && t.done == t.total) Sys.println('  ✓ $c — ${t.done}/${t.total} tasks');
		}
		Sys.println("━━ IN FLIGHT ━━");
		var any = false;
		for (c in all) {
			final t = tasksOf(c);
			if (t.done > 0 && t.done < t.total) {
				Sys.println('  → $c — ${t.done}/${t.total} ${bar(t.done, t.total)}');
				any = true;
			}
		}
		if (!any) Sys.println("  (no change in flight)");
		Sys.println('━━ HORIZON (wave ${st.wave} of 5) ━━');
		for (w in WAVES) {
			final line = [
				for (c in w.cs)
					if (all.indexOf(c) >= 0) {
						final t = tasksOf(c);
						'$c [${t.done}/${t.total}]';
					}
			];
			if (line.length > 0) Sys.println('  wave ${w.n}: ${line.join(" ∥ ")}');
		}
		// Unscheduled is derived, never listed: a change in no wave with nothing
		// ticked is work nobody has started. Read from a hand-written list, this
		// line omitted every change added after the list was last edited.
		final sched = [for (w in WAVES) for (c in w.cs) c];
		final un = [for (c in all) if (sched.indexOf(c) < 0 && !DEAD.exists(c) && tasksOf(c).done == 0) c];
		if (un.length > 0) Sys.println('  unscheduled: ${un.join(" ")}');
		final t = tally(st);
		Sys.println('━━ ${t.done} DONE · ${t.open} OPEN · COMMIT ${git(["rev-list", "--count", "HEAD"])} ━━');
		Sys.println("━━ OPEN GATES ━━");
		final park:Array<String> = st.parked == null ? [] : st.parked;
		var n = 0;
		for (k in SITS) {
			final rows = [for (p in park) if (sit(p) == k) p];
			if (rows.length == 0) continue;
			Sys.println('  $k');
			for (p in rows) {
				n++;
				Sys.println('    $n. ${head(PARK.replace(p.trim(), ""), 92)}');
			}
		}
		if (n == 0) Sys.println("  (none open to the user)");
		// A USER item standing in `next` is a misfiled gate, not a queued unit:
		// the queue is what an agent can work. Named so it gets moved, not read.
		final bad = [for (i in (st.next == null ? [] : (st.next : Array<String>))) if (USERQ.match(i.trim())) i];
		if (bad.length > 0) {
			Sys.println('  MISFILED — ${bad.length} USER item(s) in next; file by sitting in parked');
			for (b in bad) Sys.println('    ${head(ROLE.replace(b.trim(), ""), 92)}');
		}
	}
}
