package tasks;
import sync.Store;
class ListStore {
  static function main() {
    var ps = Store.list("./store");
    Sys.println('${ps.length} creation(s)');
    for (p in ps) Sys.println('  ${p.c}  head=${p.head}  versions=${p.n}');
  }
}
