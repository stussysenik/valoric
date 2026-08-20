package md;

import StringTools;

// Minimal markdown renderer — headings, bold, italic, code, lists, links, paragraphs.
// No dependencies, no regex engine. A single pass over the lines.
class Markdown {
  public static function render(src:String):String {
    if (src == "") return '<p class="gray i">Empty note.</p>';
    var lines = src.split("\n");
    var out = "";
    var inList = false;

    var i = 0;
    while (i < lines.length) {
      var line = lines[i];

      // Code fence
      if (StringTools.startsWith(line, "```")) {
        inList = false;
        out += '<pre class="bg-light-gray pa2 overflow-x-auto f6 code"><code>';
        i++;
        while (i < lines.length && !StringTools.startsWith(lines[i], "```")) {
          out += escape(lines[i]) + "\n";
          i++;
        }
        out += '</code></pre>';
        i++;
        continue;
      }

      // Headings
      if (StringTools.startsWith(line, "# ")) {
        inList = false;
        out += '<h1 class="f2 fw6 mt3 mb2">' + span(line.substr(2)) + '</h1>';
        continue;
      }
      if (StringTools.startsWith(line, "## ")) {
        inList = false;
        out += '<h2 class="f3 fw6 mt3 mb2">' + span(line.substr(3)) + '</h2>';
        continue;
      }
      if (StringTools.startsWith(line, "### ")) {
        inList = false;
        out += '<h3 class="f4 fw5 mt2 mb1">' + span(line.substr(4)) + '</h3>';
        continue;
      }

      // List item
      if (StringTools.startsWith(line, "- ") || StringTools.startsWith(line, "* ")) {
        if (!inList) {
          inList = true;
          out += '<ul class="list pl3 mt1 mb2">';
        }
        out += '<li class="lh-copy">' + span(line.substr(2)) + '</li>';
        if (i + 1 >= lines.length || (!StringTools.startsWith(lines[i + 1], "- ") && !StringTools.startsWith(lines[i + 1], "* "))) {
          out += '</ul>';
          inList = false;
        }
        continue;
      }

      // Horizontal rule
      if (line == "---" || line == "***") {
        inList = false;
        out += '<hr class="bb b--light-gray mt3 mb3">';
        continue;
      }

      // Empty line = paragraph break
      if (StringTools.trim(line) == "") {
        inList = false;
        continue;
      }

      // Paragraph
      inList = false;
      out += '<p class="lh-copy mb2">' + span(line) + '</p>';
    }

    return out;
  }

  // Inline spans: bold, italic, code, links.
  static function span(s:String):String {
    s = escape(s);
    s = StringTools.replace(s, "**", '<strong class="fw6">');
    s = StringTools.replace(s, "**", '</strong>');
    s = StringTools.replace(s, "*", '<i>');
    s = StringTools.replace(s, "*", '</i>');
    s = StringTools.replace(s, "`", '<code class="bg-light-gray ph1 br1 f6">');
    s = StringTools.replace(s, "`", '</code>');
    return s;
  }

  static function escape(s:String):String {
    s = StringTools.replace(s, "&", "&amp;");
    s = StringTools.replace(s, "<", "&lt;");
    s = StringTools.replace(s, ">", "&gt;");
    return s;
  }
}
