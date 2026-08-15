package ds;

// The token pack is authored in the form it is read in: keys sorted, no
// whitespace, one byte sequence per value. A token file that drifts from that
// makes every diff over it a reformatting, so the form is gated rather than
// asked for.
//
// This is NOT kernel/canonical. That serializer refuses a float — ledger v0
// has no float type — and the pack holds `hairline.retina: 0.5`, a device
// ratio that is a real number and not a ledger value. The two forms agree on
// everything they share (key order, separators, escaping); they differ only
// on the value space each domain admits, which is why the pack cannot be held
// to the ledger's rule and is held to this one.




class Canon {
	static function main() {
		var path = "ds/tokens.json";
		var raw = sys.io.File.getContent(path);
		var round =
			try write(haxe.Json.parse(raw))
			catch (e: Dynamic) {
				Sys.println("FAIL: " + path + " does not parse: " + Std.string(e));
				Sys.exit(1);
				return;
			}
		if (raw == round) {
			Sys.println("OK: " + path + " is canonical (" + raw.length + " bytes)");
			Sys.exit(0);
		}
		Sys.println("FAIL: " + path + " is not canonical");
		Sys.println("      authored " + raw.length + " bytes, canonical " + round.length);
		Sys.println("      first divergence at byte " + at(raw, round));
		Sys.exit(1);
	}

	// Objects and arrays are written here so key order is this file's decision;
	// every leaf goes through the standard writer, so string escaping and
	// number formatting are not a second implementation.
	static function write(v: Dynamic): String {
		if (Std.isOfType(v, Array)) {
			var a: Array<Dynamic> = v;
			return "[" + [for (x in a) write(x)].join(",") + "]";
		}
		if (Reflect.isObject(v) && !Std.isOfType(v, String)) {
			var keys = Reflect.fields(v);
			keys.sort(Reflect.compare);
			return "{" + [for (k in keys)
				haxe.Json.stringify(k) + ":" + write(Reflect.field(v, k))].join(",") + "}";
		}
		return haxe.Json.stringify(v);
	}

	// The offset a reader would have to look at, so the failure names a place
	// in the file instead of asking for a diff of two long lines.
	static function at(a: String, b: String): Int {
		var n = a.length < b.length ? a.length : b.length;
		for (i in 0...n) if (a.charCodeAt(i) != b.charCodeAt(i)) return i;
		return n;
	}
}
