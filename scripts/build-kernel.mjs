import * as esbuild from 'esbuild';
import { existsSync, mkdirSync } from 'node:fs';

const watch = process.argv.includes('--watch');
const outdir = 'bin';

if (!existsSync(outdir)) mkdirSync(outdir, { recursive: true });

/** @type {import('esbuild').BuildOptions} */
const options = {
  entryPoints: ['kernel/eval/lit-runtime.ts'],
  bundle: true,
  format: 'iife',
  outfile: `${outdir}/kernel.js`,
  target: 'es2020',
  minify: !watch,
  sourcemap: watch,
  logLevel: 'info',
};

if (watch) {
  const ctx = await esbuild.context(options);
  await ctx.watch();
  console.log('[build-kernel] watching kernel/eval/lit-runtime.ts...');
} else {
  await esbuild.build(options);
  console.log('[build-kernel] built bin/kernel.js');
}
