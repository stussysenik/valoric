// Q-emit-1: the emitted units are mounted in a browser and driven by hand.
//
// Every unit under bin/emit/ is bytes a Haxe walk wrote — nothing here edits,
// wraps, or adapts one. The mount functions differ only where the frameworks
// differ (a root, a component instance, an app instance), which is the same
// seam Target.hx isolates into lit/read/field.
//
// Two directories, one law. `a/` holds the corpus, whose bytes the goldens fix;
// `gen/` holds the recorded generations, written by `tests.Emitted tape`. A
// generated document reaches the browser through the same walk the corpus does
// — that is the whole claim, and naming either directory in a mount would have
// broken it.
//
// run/ is a gate, not a product: the picker, the files row and the source pane
// are gone (swap-one), so this page drives itself. Every document on disk is
// mounted through every frame that has a runtime, one at a time, and the stage
// reports the count of mounts that drew no row. The build compiles every module
// the globs name, so a document that does not compile fails the gate before a
// browser ever opens.

import '../ds/valoric.css'
import './run.css'

import { createElement } from 'react'
import { createRoot } from 'react-dom/client'
import { mount as svelteMount, unmount as svelteUnmount } from 'svelte'
import { createApp } from 'vue'

// Lazy on purpose: eager would compile every component of every document at
// load. One document is on screen at a time, so one is what gets built.
const REACT = import.meta.glob('../bin/emit/{a,gen}/*.react/App.jsx')
const SVELTE = import.meta.glob('../bin/emit/{a,gen}/*.svelte/App.svelte')
const VUE = import.meta.glob('../bin/emit/{a,gen}/*.vue/App.vue')

// Each mount takes the stage element and the module, and answers its own
// disposer, so the switch never needs to know which framework it is tearing
// down.
const mountReact = (el, mod) => {
  const root = createRoot(el)
  root.render(createElement(mod.default))
  return () => root.unmount()
}

const mountSvelte = (el, mod) => {
  const app = svelteMount(mod.default, { target: el })
  return () => svelteUnmount(app)
}

const mountVue = (el, mod) => {
  const app = createApp(mod.default)
  app.mount(el)
  return () => app.unmount()
}

// Registry order is kernel/emit/Target.hx's order: react, next, svelte, vue.
// Next is React's project form — its page carries the same component under a
// "use client" directive, so it runs on the same mount and shows three files.
// `html` is a fragment with no runtime beside it; it is source, never a mount.

const TARGETS = [
  { name: 'react', dir: 'react', mount: mountReact, mods: REACT, file: 'App.jsx' },
  { name: 'next', dir: 'next', mount: mountReact, mods: REACT, file: 'App.jsx', from: 'react' },
  { name: 'svelte', dir: 'svelte', mount: mountSvelte, mods: SVELTE, file: 'App.svelte' },
  { name: 'vue', dir: 'vue', mount: mountVue, mods: VUE, file: 'App.vue' },
]

// A project path is `../bin/emit/<bin>/<stem>.<target>/<unit>`. The stem is the
// document's own path with separators folded, so it is the one key both the
// module globs and the source glob are indexed by.
const PROJ = /^\.\.\/bin\/emit\/([^/]+)\/(.+)\.([^./]+)\/(.+)$/

// The document set is the react projects, since every document emits through
// every target. Order is the emitted order: corpus first, generations after.
const DOCS = Object.keys(REACT).map((k) => {
  const m = PROJ.exec(k)
  return { bin: m[1], stem: m[2], id: `${m[1]}/${m[2]}` }
})

// One naming rule for both directories: the last segment of a folded path, less
// the record number a sweep prefixes. `kernel_corpus_todos` reads `todos`;
// `003-a-comic-book-shop` reads `a comic book shop`.
const say = (stem) => stem.split('_').pop().replace(/^\d+-/, '').replace(/-/g, ' ')

const stage = document.getElementById('stage')

let dispose = null

// One row renders exactly one span (a text node of the document), in every
// target. The count is read off the DOM, so all four are measured the same way.
const rows = () => stage.querySelectorAll('span').length

const report = () => {
  stage.dataset.rows = String(rows())
}

new MutationObserver(report).observe(stage, { childList: true, subtree: true })

// The page is a gate, so it drives itself: every document through every
// mountable frame, one at a time, and a mount that draws no row is named.
async function drive() {
  let mounted = 0
  let empty = 0
  for (const d of DOCS) {
    for (const t of TARGETS) {
      if (dispose) dispose()
      dispose = null
      stage.replaceChildren()
      const at = `../bin/emit/${d.bin}/${d.stem}.${t.from ?? t.dir}/${t.file}`
      const mod = await t.mods[at]()
      dispose = t.mount(stage, mod)
      await new Promise((r) => setTimeout(r, 20))
      const n = rows()
      mounted++
      if (n === 0) empty++
      console.log(`${say(d.stem)} @ ${t.name}: ${n} rows`)
    }
  }
  stage.dataset.mounts = `${mounted} mounts, ${empty} drew no row`
  console.log(`Emitted: ${mounted} mounts, ${empty} drew no row`)
  if (dispose) dispose()
}

drive()
