// Q-emit-1: the emitted units are mounted in a browser and driven by hand.
//
// Every unit under bin/emit/a/ is bytes the goldens fix — nothing here edits,
// wraps, or adapts one. The three mount functions differ only where the
// frameworks differ (a root, a component instance, an app instance), which is
// the same seam Target.hx isolates into lit/read/field.
//
// One document, four renderings. The picker switches which rendering is
// running and which source is shown; the row count reads the DOM and is
// therefore the same derivation for all four — the structures agree because
// one walk emitted them.

import '../ds/valoric.css'
import './run.css'

import { createElement } from 'react'
import { createRoot } from 'react-dom/client'
import { mount as svelteMount, unmount as svelteUnmount } from 'svelte'
import { createApp } from 'vue'

import ReactApp from '../bin/emit/a/todos.react/App.jsx'
import SvelteApp from '../bin/emit/a/todos.svelte/App.svelte'
import VueApp from '../bin/emit/a/todos.vue/App.vue'

import reactSrc from '../bin/emit/a/todos.react/App.jsx?raw'
import nextPage from '../bin/emit/a/todos.next/app/page.jsx?raw'
import nextLayout from '../bin/emit/a/todos.next/app/layout.jsx?raw'
import nextPkg from '../bin/emit/a/todos.next/package.json?raw'
import svelteSrc from '../bin/emit/a/todos.svelte/App.svelte?raw'
import vueSrc from '../bin/emit/a/todos.vue/App.vue?raw'

// Each mount takes the stage element and answers its own disposer, so the
// switch never needs to know which framework it is tearing down.

const mountReact = (el) => {
  const root = createRoot(el)
  root.render(createElement(ReactApp))
  return () => root.unmount()
}

const mountSvelte = (el) => {
  const app = svelteMount(SvelteApp, { target: el })
  return () => svelteUnmount(app)
}

const mountVue = (el) => {
  const app = createApp(VueApp)
  app.mount(el)
  return () => app.unmount()
}

// Registry order is kernel/emit/Target.hx's order: react, next, svelte, vue.
// Next is React's project form — its page carries the same component under a
// "use client" directive, so it runs on the same mount and shows three files.

const TARGETS = [
  { name: 'react', mount: mountReact, files: [['App.jsx', reactSrc]] },
  {
    name: 'next',
    mount: mountReact,
    files: [
      ['app/page.jsx', nextPage],
      ['app/layout.jsx', nextLayout],
      ['package.json', nextPkg],
    ],
  },
  { name: 'svelte', mount: mountSvelte, files: [['App.svelte', svelteSrc]] },
  { name: 'vue', mount: mountVue, files: [['App.vue', vueSrc]] },
]

const stage = document.getElementById('stage')
const picker = document.getElementById('picker')
const filesRow = document.getElementById('files')
const code = document.getElementById('code')
const count = document.getElementById('count')

let dispose = null
let target = TARGETS[0]
let file = 0

// One row renders exactly one span (the item's text field), in every target.
const rows = () => stage.querySelectorAll('span').length

const readCount = () => {
  const n = rows()
  count.textContent = `${n} ${n === 1 ? 'row' : 'rows'}`
}

new MutationObserver(readCount).observe(stage, { childList: true, subtree: true })

function paintSource() {
  filesRow.replaceChildren(
    ...target.files.map(([path], i) => {
      const b = document.createElement('button')
      b.textContent = path
      b.setAttribute('aria-selected', String(i === file))
      b.onclick = () => {
        file = i
        paintSource()
      }
      return b
    })
  )
  code.textContent = target.files[file][1]
  code.scrollTop = 0
}

function select(next) {
  if (dispose) dispose()
  stage.replaceChildren()
  target = next
  file = 0
  dispose = target.mount(stage)
  for (const b of picker.children) {
    b.setAttribute('aria-selected', String(b.textContent === target.name))
  }
  paintSource()
  readCount()
}

picker.replaceChildren(
  ...TARGETS.map((t) => {
    const b = document.createElement('button')
    b.textContent = t.name
    b.onclick = () => select(t)
    return b
  })
)

select(TARGETS[0])
