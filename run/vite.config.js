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
})
