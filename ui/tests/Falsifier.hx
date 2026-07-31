package ui.tests;

// The falsifier harness runs in a headless page with no driver to read it, so
// it reports by requesting a URL and the server writes that request to its log.
// This reads the line back and prints what the harness said, verbatim.
//
// Exit 1 on the falsifier line and on a run that reported nothing: a gate that
// cannot find its number must not read as a green one.
class Falsifier {
  static final MARK = "GET /FALSIFIER?";

  static function main() {
    var args = Sys.args();
    if (args.length < 1) {
      Sys.println("Falsifier: name the server log to read");
      Sys.exit(2);
    }
    if (!sys.FileSystem.exists(args[0])) {
      Sys.println("NO REPORT: " + args[0] + " does not exist");
      Sys.exit(1);
    }
    var query = last(sys.io.File.getContent(args[0]));
    if (query == null) {
      Sys.println("NO REPORT: the harness never reported — the session did not finish");
      Sys.exit(1);
    }
    var json = param(query, "json");
    var line = param(query, "line");
    if (json == null || line == null) {
      Sys.println("NO REPORT: the reported line carries no distribution");
      Sys.exit(1);
    }
    Sys.println(json);
    Sys.println(line);
    Sys.exit(StringTools.startsWith(line, "PASS:") ? 0 : 1);
  }

  // The last report wins: a log may hold a retried load, and the session that
  // finished is the one that spoke last.
  static function last(log: String): Null<String> {
    var found: Null<String> = null;
    for (l in log.split("\n")) {
      var i = l.indexOf(MARK);
      if (i < 0) continue;
      var rest = l.substr(i + MARK.length);
      var end = rest.indexOf(" ");
      found = end < 0 ? rest : rest.substr(0, end);
    }
    return found;
  }

  static function param(query: String, name: String): Null<String> {
    for (pair in query.split("&")) {
      var eq = pair.indexOf("=");
      if (eq < 0) continue;
      if (pair.substr(0, eq) == name) return StringTools.urlDecode(pair.substr(eq + 1));
    }
    return null;
  }
}
