// The seat that closes Q-emit-1: the JS toolchain the Haxe tree refused to
// admit, held in one directory that generates nothing and owns no truth.
//
// Emitted units are read from bin/emit/a/ in place. Nothing is copied — a copy
// would be a second home for bytes the goldens already fix, and it would drift
// the moment the gate re-emits.
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import vue from '@vitejs/plugin-vue'
import { svelte } from '@sveltejs/vite-plugin-svelte'

export default defineConfig({
  // One plugin per target, in registry order. A target absent here is a target
  // the page cannot show — the same closed set Target.hx holds, no wider.
  plugins: [react(), vue(), svelte()],
  server: {
    // bin/ and ds/ sit above this root; both are generated and read-only here.
    fs: { allow: ['..'] },
  },
  build: {
    rollupOptions: {
      // A generated document may name an image its owner places beside the app
      // — record 012 asks for /truck-location.png and no such byte is in the
      // tree. The seat holds no asset pipeline (assets are typed nodes, not a
      // second build), so an absolute image reference is left exactly as the
      // walk wrote it and resolves, or does not, where the app is served.
      external: (id) => /^\/[^/].*\.(png|jpe?g|gif|svg|webp)$/i.test(id),
    },
  },
})
