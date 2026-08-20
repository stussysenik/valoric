package;

import Generate;
import Serve;
import Sites;

// Site — the one entry into the compiled product module.
//
// Vercel compiles each /api file into its own function instance, and an
// in-memory store cannot span instances. So the whole product lives in
// ONE compiled module behind ONE function: generate, serve, edit, and
// list all read and write the same module-level JStore. A creation
// generated now is served from the same warm instance seconds later —
// the levelsio "type a sentence, get a live URL" loop, zero COGS.
//
// The wrapper api/index.js routes HTTP to these four bridges.

@:expose("Site")
class Site {
  public static function main(): Void {
    // Root for -dce full; the wrapper calls the exposed bridges.
  }

  @:expose('handleGenerate')
  public static function handleGenerate(body: String): String return Generate.handle(body);

  @:expose('handleServe')
  public static function handleServe(id: String): String return Serve.handle(id);

  @:expose('handleEdit')
  public static function handleEdit(id: String): String return Serve.handleEdit(id);

  @:expose('handleSites')
  public static function handleSites(): String return Sites.handle();
}