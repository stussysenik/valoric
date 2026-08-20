import { execSync } from "node:child_process";
import { existsSync } from "node:fs";

// Valoric is a Haxe-to-JS pipeline: the product kernel is Haxe, the web seam is
// the compiled bin/canvas.js it emits, and bin/dom.html is the page that runs
// it. Vite is the dev server and the live-reload bus — it does not compile
// Haxe. A thin plugin runs the same two haxe invocations ui/serve.sh does,
// then hands the freshly built canvas.js to Vite, which serves it and reloads
// the page the instant the bytes change. The loop is: edit .hx -> haxe
// recompiles -> canvas.js mtime flips -> Vite HMR fires -> page updates.
const root = process.cwd();
const outJs = `${root}/bin/canvas.js`;

// One build: creations index, then the page artifact. Mirrors ui/serve.sh
// exactly so the dev server and the shipped page read from one source.
function build() {
  const t0 = Date.now();
  try {
    execSync(
      `haxe -cp tasks --run Creations && ` +
        `haxe -cp tasks -cp kernel --run Templates && ` +
        `haxe --resource ds/tokens.json@tokens ` +
        `--resource kernel/tests/golden/counter.json@counter ` +
        `--resource kernel/corpus/clock.json@clock ` +
        `--resource kernel/corpus/menu.json@menu ` +
        `--resource bin/creations.json@creations ` +
        `--resource bin/templates.json@templates ` +
        `--main ui.Main --js bin/canvas.js`,
      { stdio: "inherit", cwd: root }
    );
    console.log(`[haxe] built canvas.js in ${Date.now() - t0}ms`);
    return true;
  } catch (e) {
    console.error(`[haxe] build failed (${Date.now() - t0}ms)`);
    return false;
  }
}

// The plugin: build once on server start, then watch the Haxe sources and the
// embedded resources and rebuild on change. A full page reload is the right
// granularity here — canvas.js is one bundle the page boots as a unit, so a
// module-level HMR swap would desync the running app from its source.
function haxeBuild() {
  let ready = false;
  return {
    name: "haxe-build",
    // Build before Vite serves the first request, so the page never opens on
    // stale bytes the way the python http.server did.
    configResolved() {
      build();
      ready = true;
    },
    configureServer(server) {
      const { watcher } = server;
      // Watch source dirs only. bin/ is build output — watching it creates
      // an infinite loop: build writes bin/*.json -> watcher fires -> rebuild.
      ["ui", "kernel", "ds", "tasks"].forEach((dir) => watcher.add(`${root}/${dir}`));
      // Rebuild on .hx / source-json / .css touch. Skip bin/*.json (generated)
      // but still pick up embedded resources in ds/, kernel/, kernel/tests/.
      let timer = null;
      watcher.on("change", (p) => {
        if (!ready) return;
        if (!/\.(hx|json|css)$/.test(p)) return;
        if (p.startsWith(`${root}/bin/`)) return;
        clearTimeout(timer);
        timer = setTimeout(() => {
          if (build()) server.ws.send({ type: "full-reload" });
        }, 60);
      });
    },
  };
}

export default {
  root,
  // bin/dom.html references ../bin/canvas.js and ../ds/valoric.css by hand, so
  // we serve from repo root and let those relative paths resolve as they did
  // under http.server — zero edits to the page.
  server: {
    port: 8011,
    host: "127.0.0.1",
    open: "/bin/dom.html",
    // canvas.js is the artifact; Vite must not pre-bundle it.
    fs: { allow: [".."] },
  },
  plugins: [haxeBuild()],
  build: {
    rollupOptions: {
      input: `${root}/bin/dom.html`,
    },
  },
};
