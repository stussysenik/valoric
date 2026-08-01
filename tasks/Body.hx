// Body.hx — the body, derived. One body, five registers, three renderings.
//
// DOCS/VALORIC.mdx carries the five registers. Four of them are derived and
// live in `<!-- gen:NAME -->` regions, in the README.md idiom: the direction
// register (capability, what and why, gate, status), the state register (what
// is true right now), and the record register (fold of the append-only
// sources plus the open questions). The demo register's build dates are
// derived from artifact mtimes; its entries are authored in a `register:demo`
// table. The direction register's rows are authored in a `register:direction`
// table; the status column is always computed, never typed. The sales
// register is authored prose in a `register:sales` table and rendered as the
// head of DOCS/SALES.md, above the derived direction and demo tables.
//
//   haxe -cp tasks --run Body             write VALORIC.mdx regions + SALES.md
//   haxe -cp tasks --run Body --check     exit 1 when a regeneration would change anything
//   haxe -cp tasks --run Body --sales     write DOCS/SALES.md only
//   haxe -cp tasks --run Body --fold      the evidence checks: the stale-scale fold and
//                                         the open-question closing-act law (exit 1 on either)
//
// Run from the repository root; every path is relative to it. `VALORIC_STATE`
// overrides the state file, so a seeded violation can be proven without
// touching the tracked record (the lint red-first discipline).
//
// The status law (spec: capability status is closed and enforced): a
// capability is `built` only when its tasks are complete, its named gate
// script exists, and a passing result for it is on record; `specced` when an
// approved change exists but it is not built; `open` when it has no change
// folder. A hand-typed status is a lint failure, so this table is the only
// status writer.

using StringTools;

typedef Cap = {name:String, what:String, gate:String, record:String, folder:Bool, done:Int, total:Int, status:String};
typedef Demo = {noun:String, proves:String, art:String, from:String, url:String};

class Body {
	// The capability → gate evidence map. The status is derived from these,
	// never asserted. `record` is the state.json key whose value is the result
	// of the named gate script; empty means no result is on record.
	static final GATE:Map<String, {g:String, r:String}> = [
		"face" => {g: "ds/verify_ds.sh", r: "face_tokens"},
		"ledger" => {g: "kernel/verify_m10.sh", r: "ledger_canonical"},
		"kernel" => {g: "kernel/verify_ircore.sh", r: "ircore"},
		"canvas" => {g: "ui/verify_canvas.sh", r: "canvas"},
		"workspace" => {g: "ui/verify_canvas.sh", r: "workspace_surfaces"},
		"scale" => {g: "kernel/verify_scale.sh", r: "scale_retarget"},
		"ship" => {g: "sync/verify_ship.sh", r: "ship_sync"},
		"mac" => {g: "mac/verify_mac.sh", r: "mac_shell"},
		"morph" => {g: "kernel/verify_morph.sh", r: "morph"},
		"golem" => {g: "kernel/verify_golem.sh", r: "golem_seam"},
		"emit" => {g: "kernel/verify_emit.sh", r: "emit"},
		"nav" => {g: "ui/verify_canvas.sh", r: "nav"},
		"clock" => {g: "ui/verify_canvas.sh", r: "canvas_clock"},
		"data" => {g: "kernel/verify_corpus.sh", r: ""},
		"studio" => {g: "sync/verify_ship.sh", r: "studio"},
		"range" => {g: "kernel/verify_range.sh", r: ""},
		"body" => {g: "DOCS/lint.sh", r: "body_gate"},
	];

	// Same closed set as Readme.hx — an open question closes in one of these
	// sittings, or it is not filed.
	static final SITS = ["DEVICE", "REVIEW", "DECIDE", "SCHOLAR"];

	static function main() {
		final args = Sys.args();
		final mode = args.length > 0 ? args[0] : "write";
		switch mode {
			case "--check": Sys.exit(check());
			case "--sales": writeSales(); Sys.exit(0);
			case "--fold": Sys.exit(fold(true));
			default: writeAll();
		}
	}

	static function statePath():String {
		final v = Sys.getEnv("VALORIC_STATE");
		return v != null && v != "" ? v : "tasks/state.json";
	}

	static function state():Dynamic
		return haxe.Json.parse(sys.io.File.getContent(statePath()));

	static function git(args:Array<String>):String {
		final p = new sys.io.Process("git", args);
		final out = p.stdout.readAll().toString();
		p.close();
		return out.trim();
	}

	static function cmp(a:String, b:String):Int
		return a < b ? -1 : (a > b ? 1 : 0);

	// ── records ────────────────────────────────────────────────────────────

	static function changes():Array<String> {
		final out = [
			for (d in sys.FileSystem.readDirectory("openspec/changes"))
				if (d != "archive" && sys.FileSystem.isDirectory('openspec/changes/$d')) d
		];
		out.sort(cmp);
		return out;
	}

	static function tasksOf(c:String):{done:Int, total:Int} {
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

	// The two headline numbers, replicated from Readme.hx so the board and the
	// body cannot disagree: dead changes and unapproved ones are subtracted,
	// user-owned open tasks are removed from the open count.
	static function tally(st:Dynamic):{done:Int, open:Int} {
		final acc = st.accounting;
		final skip = new Map<String, Bool>();
		skip.set("edit", true);
		if (acc != null && acc.not_approved != null)
			for (f in Reflect.fields(acc.not_approved)) skip.set(f, true);
		var done = 0, open = 0;
		for (c in changes()) {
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

	// A passing result on record: the passed-prefix shapes the tree writes,
	// plus the ALL GATES PASSED sentence the gate scripts themselves print.
	static function pass(v:String):Bool {
		final t = v.toLowerCase();
		return t.startsWith("passed") || t.startsWith("pass") || t.indexOf("all gates passed") >= 0;
	}

	static function gateNames(st:Dynamic):Array<String> {
		final g = st.gates;
		final names = g == null ? [] : Reflect.fields(g);
		names.sort(cmp);
		return names;
	}

	static function gateCount(st:Dynamic):{p:Int, n:Int} {
		final names = gateNames(st);
		var p = 0;
		for (k in names) if (pass(Std.string(Reflect.field(st.gates, k)))) p++;
		return {p: p, n: names.length};
	}

	static function flat(s:String):String
		return ~/\s+/g.replace(s, " ").trim();

	static function cell(s:String):String
		return flat(s).replace("|", "\\|");

	static function clip(s:String, n:Int):String {
		final t = flat(s);
		return t.length <= n ? t : t.substr(0, n - 1).rtrim() + "…";
	}

	// ── the authored sources in the body ───────────────────────────────────

	static function body():String
		return sys.io.File.getContent("DOCS/VALORIC.mdx");

	static function between(doc:String, open:String, close:String):String {
		final a = doc.indexOf(open);
		final b = doc.indexOf(close, a >= 0 ? a : 0);
		if (a < 0 || b < a) return "";
		return doc.substr(a + open.length, b - a - open.length);
	}

	static function srcDirection(doc:String):Array<{name:String, what:String, line:Int}> {
		final raw = between(doc, "<!-- register:direction -->", "<!-- /register:direction -->");
		final out = [];
		var ln = 0;
		for (l in raw.split("\n")) {
			ln++;
			final t = l.trim();
			if (!t.startsWith("| `")) continue;
			final c = [for (x in t.split("|")) x.trim()];
			if (c.length < 3) continue;
			final name = ~/`([^`]+)`/.replace(c[1], "$1");
			out.push({name: name, what: c[2], line: ln});
		}
		return out;
	}

	static function srcDemo(doc:String):Array<Demo> {
		final raw = between(doc, "<!-- register:demo -->", "<!-- /register:demo -->");
		final out = [];
		for (l in raw.split("\n")) {
			final t = l.trim();
			if (!t.startsWith("| ")) continue;
			final c = [for (x in t.split("|")) x.trim()];
			if (c.length < 6 || c[2] == "---" || c[1] == "Noun") continue;
			final noun = c[1];
			final proves = ~/`([^`]+)`/.replace(c[2], "$1");
			out.push({noun: noun, proves: proves, art: c[3], from: c[4], url: c[5]});
		}
		return out;
	}

	// Status is derived, once, here. built needs all three evidences; a
	// capability with no change folder can hold only open.
	static function statusOf(st:Dynamic, name:String, t:{done:Int, total:Int}):String {
		if (!sys.FileSystem.exists('openspec/changes/$name')) return "open";
		final ev = GATE.exists(name) ? GATE.get(name) : {g: "", r: ""};
		if (t.total == 0 || t.done != t.total) return "specced";
		if (ev.g == "" || !sys.FileSystem.exists(ev.g)) return "specced";
		final v = st.gates;
		if (ev.r == "" || Reflect.field(v, ev.r) == null) return "specced";
		return pass(Std.string(Reflect.field(v, ev.r))) ? "built" : "specced";
	}

	static function caps(doc:String):Array<Cap> {
		final st = state();
		final out = [];
		for (s in srcDirection(doc)) {
			final ev = GATE.exists(s.name) ? GATE.get(s.name) : {g: "", r: ""};
			final t = tasksOf(s.name);
			out.push({
				name: s.name, what: s.what, gate: ev.g, record: ev.r,
				folder: sys.FileSystem.exists('openspec/changes/${s.name}'),
				done: t.done, total: t.total,
				status: statusOf(st, s.name, t),
			});
		}
		return out;
	}

	// ── regions ────────────────────────────────────────────────────────────

	static function regDirection(doc:String):String {
		final rows = ["| Capability | What it is and why | Gate | Status |", "|---|---|---|---|"];
		for (c in caps(doc)) {
			final gate = c.gate == "" ? "—" : (c.record == "" ? '`${c.gate}`' : '`${c.gate}` · `${c.record}`');
			final tasks = c.folder ? '${c.done}/${c.total} tasks' : "no change folder";
			rows.push('| `${c.name}` | ${cell(c.what)} | $gate | **${c.status}** — $tasks |');
		}
		return rows.join("\n");
	}

	static function regState():String {
		final st = state();
		final t = tally(st);
		final g = gateCount(st);
		return [
			"| | |",
			"|---|---|",
			'| Wave | **${st.wave} of 5** |',
			'| Tasks | **${t.done} done · ${t.open} open** (${t.done + t.open == 0 ? "—" : Math.round(100 * t.done / (t.done + t.open)) + "%"} of implementable) |',
			'| Gates | **${g.p} of ${g.n} passing** |',
			'| State recorded | ${st.updated} |',
			'| Blocked | ${st.blocked == true ? "yes" : "no"} |',
			'| Commits | **${git(["rev-list", "--count", "HEAD"])}** |',
		].join("\n");
	}

	static function countSections(f:String):Int {
		if (!sys.FileSystem.exists(f)) return 0;
		var n = 0;
		for (l in sys.io.File.getContent(f).split("\n"))
			if (l.startsWith("## ")) n++;
		return n;
	}

	static final DROW = ~/^\|\s*D[0-9]+\s*\|/;
	static final ORDER = ["agreed", "contested", "superseded", "proposed"];

	static function decisionsTally():String {
		final src = sys.io.File.getContent("DOCS/DECISIONS.md");
		final tally = new Map<String, Int>();
		var rows = 0;
		for (line in src.split("\n")) {
			if (!DROW.match(line)) continue;
			rows++;
			final c = [for (x in line.trim().split("|")) x.trim()];
			if (c.length < 4) continue;
			final status = c[3].toLowerCase();
			var found = "proposed", at = status.length;
			for (w in ORDER) {
				final i = status.indexOf(w);
				if (i >= 0 && i < at) { at = i; found = w; }
			}
			tally.set(found, (tally.exists(found) ? tally.get(found) : 0) + 1);
		}
		return '$rows rows · '
			+ [for (w in ORDER) if (tally.exists(w)) '**${tally.get(w)}** $w'].join(" · ");
	}

	static function sessions():{n:Int, last:String} {
		if (!sys.FileSystem.exists("tasks/session.log")) return {n: 0, last: "—"};
		final lines = [for (l in sys.io.File.getContent("tasks/session.log").split("\n")) if (l.trim() != "") l];
		final last = lines.length > 0 ? clip(lines[lines.length - 1], 90) : "—";
		return {n: lines.length, last: last};
	}

	// Open questions: the record register's one typed shape. Each parked item
	// is an uncertainty; its sitting prefix is the single act that closes it.
	static function openQuestions(st:Dynamic):String {
		final items:Array<String> = st.parked == null ? [] : (st.parked : Array<String>);
		final rows = ["| Question | Date | Holder | Closing act |", "|---|---|---|---|"];
		for (p in items) {
			final t = p.trim();
			var sit = "DECIDE";
			for (k in SITS) if (t.startsWith(k + " —")) sit = k;
			final bodyTxt = t.startsWith(sit + " —") ? t.substr(sit.length + 3) : t;
			final dm = ~/2026-\d\d-\d\d/;
			final d = dm.match(bodyTxt) ? dm.matched(0) : "—";
			final hm = ~/\(([^()]{3,60})\)/;
			final h = hm.match(bodyTxt) ? clip(hm.matched(1), 40) : "—";
			rows.push('| ${cell(clip(bodyTxt, 84))} | $d | $h | $sit |');
		}
		return rows.join("\n");
	}

	static function regRecord(st:Dynamic):String {
		final s = sessions();
		return [
			"The record register is a fold of the append-only sources; the lint",
			"holds each source against HEAD and refuses deletion or rewrite — a",
			"superseding entry retains the original verbatim.",
			"",
			"| Source | Role | On record |",
			"|---|---|---|",
			'| `DOCS/DECISIONS.md` | decisions | ${decisionsTally()} |',
			'| `DOCS/READINGS.md` | readings | **${countSections("DOCS/READINGS.md")}** entries |',
			'| `tasks/session.log` | sessions | **${s.n}** lines · latest: ${s.last} |',
			'| `tasks/lessons.md` | lessons | **${countSections("tasks/lessons.md")}** dated entries |',
			'| `DOCS/journal.md` | product journal | **${countSections("DOCS/journal.md")}** dated entries |',
			"",
			"**Open questions** — an uncertainty is a shape: question, date, holder,",
			"and the one sitting that closes it.",
			"",
			openQuestions(st),
		].join("\n");
	}

	static function mtime(f:String):Float
		return sys.FileSystem.stat(f).mtime.getTime() / 1000;

	static function fmt(t:Float):String {
		final d = Date.fromTime(t * 1000);
		return '${d.getFullYear()}-${d.getMonth() + 1 < 10 ? "0" : ""}${d.getMonth() + 1}-'
			+ '${d.getDate() < 10 ? "0" : ""}${d.getDate()} ${d.getHours() < 10 ? "0" : ""}${d.getHours()}:'
			+ '${d.getMinutes() < 10 ? "0" : ""}${d.getMinutes()}';
	}

	static function regDemo(doc:String):String {
		final rows = ["| Noun | Proves | Artifact | From | URL | Built |", "|---|---|---|---|---|---|"];
		for (d in srcDemo(doc)) {
			final built = sys.FileSystem.exists(d.art) ? fmt(mtime(d.art)) : "—";
			rows.push('| ${d.noun} | `${d.proves}` | `${d.art}` | `${d.from}` | ${d.url} | $built |');
		}
		return rows.join("\n");
	}

	// ── sales ──────────────────────────────────────────────────────────────

	static function sales(doc:String):String {
		final reg = between(doc, "<!-- register:sales -->", "<!-- /register:sales -->").trim();
		if (reg == "") {
			Sys.stderr().writeString('body: register:sales missing from DOCS/VALORIC.mdx — the sales head renders empty\n');
		}
		final built = [for (c in caps(doc)) if (c.status == "built") c];
		final rows = ["| Capability | What it is |", "|---|---|"];
		for (c in built) rows.push('| `${c.name}` | ${cell(c.what)} |');
		final demos = ["| Noun | Proves | URL | Built |", "|---|---|---|---|"];
		for (d in srcDemo(doc))
			if (sys.FileSystem.exists(d.art))
				demos.push('| ${d.noun} | `${d.proves}` | ${d.url} | ${fmt(mtime(d.art))} |');
		return [
			"# Valoric — the business problem and the offering",
			"",
			"Rendered from the one body (`DOCS/VALORIC.mdx`, the sales register over",
			"the direction and demo registers) by `tasks/Body.hx`. The prose below is",
			"the register itself; the tables beneath it are derived and cannot claim",
			"what is not on disk.",
			"",
			reg,
			"",
			"## What exists today",
			"",
			"Nothing above names a capability that is not built, and a demo appears",
			"only when its artifact is present and fresh. The demo URLs serve from",
			"the local build until public hosting is proven. What is not listed is",
			"not ready — there is no other sentence for it.",
			"",
			"### Built",
			"",
			rows.join("\n"),
			"",
			"### Demos",
			"",
			demos.join("\n"),
			"",
			"_NOT PROVEN: anything absent from this page — public hosting, accounts",
			"and billing among it. The record register and the state register are",
			"internal; sales speaks to built and demo only._",
		].join("\n");
	}

	// ── splice ─────────────────────────────────────────────────────────────

	static function splice(doc:String, name:String, body:String):String {
		final open = '<!-- gen:$name -->';
		final close = '<!-- /gen:$name -->';
		final a = doc.indexOf(open);
		final b = doc.indexOf(close);
		if (a < 0 || b < a) {
			Sys.stderr().writeString('body: block $name missing from DOCS/VALORIC.mdx\n');
			return doc;
		}
		return doc.substr(0, a + open.length) + "\n" + body + "\n" + doc.substr(b);
	}

	static function blocks(doc:String):Array<{name:String, body:String}> {
		final st = state();
		final out = [
			{name: "direction", body: regDirection(doc)},
			{name: "state", body: regState()},
			{name: "record", body: regRecord(st)},
		];
		// The demo dates are facts about artifacts; with no bin/ there is
		// nothing to certify, so the region is left as the last build wrote it
		// and the lint prints NOT PROVEN rather than failing (spec scenario).
		if (sys.FileSystem.exists("bin")) out.push({name: "demo", body: regDemo(doc)});
		return out;
	}

	static function writeAll():Int {
		writeSales();
		var doc = body();
		for (b in blocks(doc)) doc = splice(doc, b.name, b.body);
		sys.io.File.saveContent("DOCS/VALORIC.mdx", doc);
		Sys.println("VALORIC.mdx regenerated");
		fold(false);
		return 0;
	}

	static function writeSales() {
		sys.io.File.saveContent("DOCS/SALES.md", sales(body()));
		Sys.println("DOCS/SALES.md regenerated");
	}

	static function check():Int {
		var code = 0;
		final old = body();
		for (b in blocks(old)) {
			final a = old.indexOf('<!-- gen:${b.name} -->');
			final c = old.indexOf('<!-- /gen:${b.name} -->');
			if (a < 0 || c < a) {
				Sys.stderr().writeString('stale: gen:${b.name} — region missing from DOCS/VALORIC.mdx\n');
				code = 1;
				continue;
			}
			final onDisk = old.substr(a, c - a);
			final want = '<!-- gen:${b.name} -->\n${b.body}\n';
			if (onDisk != want) {
				Sys.stderr().writeString('stale: gen:${b.name} — run: haxe -cp tasks --run Body\n');
				final dl = onDisk.split("\n");
				final wl = want.split("\n");
				final m = dl.length < wl.length ? dl.length : wl.length;
				for (i in 0...m)
					if (dl[i] != wl[i]) {
						Sys.stderr().writeString('  on disk : $dl\n');
						Sys.stderr().writeString('  derived : $wl\n');
						break;
					}
				code = 1;
			}
		}
		if (!sys.FileSystem.exists("bin")) {
			Sys.println("not proven: demo dates and SALES demo rows — bin/ absent");
		} else {
			final wantSales = sales(old);
			if (sys.FileSystem.exists("DOCS/SALES.md")) {
				if (sys.io.File.getContent("DOCS/SALES.md") != wantSales) {
					Sys.stderr().writeString('stale: DOCS/SALES.md — run: haxe -cp tasks --run Body --sales\n');
					code = 1;
				}
			} else {
				Sys.stderr().writeString('stale: DOCS/SALES.md — missing; run: haxe -cp tasks --run Body --sales\n');
				code = 1;
			}
		}
		if (code == 0) Sys.println("VALORIC.mdx current");
		if (fold(true) != 0) code = 1;
		return code;
	}

	// ── the evidence checks (tasks 3 and 8) ────────────────────────────────

	// Board agreement (task 3): every capability's derived status against what
	// the board renders from the same boxes. A disagreement is printed with its
	// evidence, never absorbed: the board is a rendering, the evidence wins.
	static function boardAgree(doc:String) {
		var agree = 0, n = 0;
		for (c in caps(doc)) {
			n++;
			final boardBuilt = c.folder && c.total > 0 && c.done == c.total;
			if ((c.status == "built") == boardBuilt) {
				agree++;
			} else {
				final v = state().gates;
				final rec = c.record != "" && Reflect.field(v, c.record) != null
					? clip(Std.string(Reflect.field(v, c.record)), 60) : "no record";
				Sys.println('! ${c.name}: board shows ${boardBuilt ? "built" : "not built"} (${c.done}/${c.total}), evidence says ${c.status} — '
					+ (c.gate == "" ? "no gate script named" : 'gate `${c.gate}`') + ' · ${rec}');
			}
		}
		Sys.println('board-agree: $agree of $n');
	}

	// The task-8 fold: the 2026-07-29 defect — `scale` read 0/6 on the board
	// while its code was built and its gate record passed. A passing gate
	// record prefixing a capability with zero ticked tasks is that shape again;
	// the derivation refuses to report it, and the check names both sides.
	static function staleScale(st:Dynamic):Int {
		var code = 0;
		for (k in gateNames(st)) {
			if (!pass(Std.string(Reflect.field(st.gates, k)))) continue;
			final pre = k.split("_")[0];
			if (!sys.FileSystem.exists('openspec/changes/$pre')) continue;
			final t = tasksOf(pre);
			if (t.done == 0 && t.total > 0) {
				Sys.stderr().writeString('fold: $pre — gate record `$k` passed but tasks read 0/${t.total}; '
					+ 'the stale-scale shape (2026-07-29) — tick the boxes or correct the record\n');
				code = 1;
			}
		}
		return code;
	}

	// The open-question law: an uncertainty is filed with the sitting that
	// closes it, or it is not filed (spec: open questions report, they do not
	// block — so this fails the lint, never the queue).
	static function openLaw(st:Dynamic):Int {
		var code = 0;
		final items:Array<String> = st.parked == null ? [] : (st.parked : Array<String>);
		for (p in items) {
			final t = p.trim();
			var sit = false;
			for (k in SITS) if (t.startsWith(k + " —")) sit = true;
			if (!sit) {
				Sys.stderr().writeString('fold: open question without a closing act: ${clip(t, 70)} '
					+ '— file it under DEVICE, REVIEW, DECIDE or SCHOLAR\n');
				code = 1;
			}
		}
		return code;
	}

	static function fold(print:Bool):Int {
		var code = 0;
		final st = state();
		if (staleScale(st) != 0) code = 1;
		if (openLaw(st) != 0) code = 1;
		if (print) boardAgree(body());
		return code;
	}
}
