// Q-emit-1: the emitted units are mounted in a browser and driven by hand.
//
// Every unit under bin/emit/ is bytes a Haxe walk wrote — nothing here edits,
// wraps, or adapts one. The three mount functions differ only where the
// frameworks differ (a root, a component instance, an app instance), which is
// the same seam Target.hx isolates into lit/read/field.
//
// Two directories, one law. `a/` holds the corpus, whose bytes the goldens fix;
// `gen/` holds the recorded generations, written by `tests.Emitted tape`. A
// generated document reaches the browser through the same walk the corpus does
// — that is the whole claim, and naming either directory in a mount would have
// broken it.
//
// Nothing below names a document. The set is read off the filesystem, so a
// sweep that records a fifteenth ask grows the picker with no line changed.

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
const SRC = import.meta.glob('../bin/emit/{a,gen}/*/**', {
  query: '?raw',
  import: 'default',
})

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

const units = (d, t) => {
  const at = `../bin/emit/${d.bin}/${d.stem}.${t.dir}/`
  return Object.keys(SRC)
    .filter((k) => k.startsWith(at))
    .sort()
    .map((k) => [k.slice(at.length), k])
}

const stage = document.getElementById('stage')
const docsRow = document.getElementById('docs')
const picker = document.getElementById('picker')
const filesRow = document.getElementById('files')
const code = document.getElementById('code')
const count = document.getElementById('count')

let doc = DOCS[0]
let target = TARGETS[0]
let file = 0
let dispose = null

// One row renders exactly one span (a text node of the document), in every
// target. The count is read off the DOM, so all four are measured the same way.
const rows = () => stage.querySelectorAll('span').length

const readCount = () => {
  const n = rows()
  count.textContent = `${n} ${n === 1 ? 'row' : 'rows'}`
}

new MutationObserver(readCount).observe(stage, { childList: true, subtree: true })

const chosen = (nav, name) => {
  for (const b of nav.children) {
    b.setAttribute('aria-selected', String(b.dataset.name === name))
  }
}

async function paintSource() {
  const list = units(doc, target)
  if (file >= list.length) file = 0
  filesRow.replaceChildren(
    ...list.map(([path], i) => {
      const b = document.createElement('button')
      b.textContent = path
      b.dataset.name = path
      b.setAttribute('aria-selected', String(i === file))
      b.onclick = () => {
        file = i
        paintSource()
      }
      return b
    })
  )
  code.textContent = list.length ? await SRC[list[file][1]]() : ''
  code.scrollTop = 0
}

async function select(nextDoc, nextTarget) {
  if (dispose) dispose()
  dispose = null
  stage.replaceChildren()
  if (nextDoc !== doc || nextTarget !== target) file = 0
  doc = nextDoc
  target = nextTarget
  const at = `../bin/emit/${doc.bin}/${doc.stem}.${target.from ?? target.dir}/${target.file}`
  dispose = target.mount(stage, await target.mods[at]())
  chosen(docsRow, doc.id)
  chosen(picker, target.name)
  await paintSource()
  readCount()
}

const control = (nav, name, label, onclick) => {
  const b = document.createElement('button')
  b.textContent = label
  b.dataset.name = name
  b.onclick = onclick
  nav.appendChild(b)
}

docsRow.replaceChildren()
for (const d of DOCS) control(docsRow, d.id, say(d.stem), () => select(d, target))

picker.replaceChildren()
for (const t of TARGETS) control(picker, t.name, t.name, () => select(doc, t))

select(DOCS[0], TARGETS[0])
