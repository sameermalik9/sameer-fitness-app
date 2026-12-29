#!/usr/bin/env node
/*
 * Copies the web app (parent folder) into native/www for Capacitor.
 *
 * Allowlist only: the runtime files index.html actually loads.
 * Deliberately excluded:
 *   - sw.js / service worker: the native shell serves local files; a
 *     service worker would cache stale builds. index.html only registers
 *     it on http(s), so it stays inert under capacitor:// — still, do not
 *     ship it.
 *   - hanaa/, guides-extra-grids folders, markdown docs: not in the bundle.
 *   - native/ itself (no recursion).
 *
 * Run: npm run copy:web   (from native/)
 */
import { cp, mkdir, rm, stat } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const nativeDir = join(dirname(fileURLToPath(import.meta.url)), '..');
const webDir = join(nativeDir, '..');
const outDir = join(nativeDir, 'www');

const FILES = ['index.html', 'guides.js', 'guides-extra.js', 'icon.svg', 'manifest.webmanifest'];
const DIRS = ['guides', 'guides-extra'];

await rm(outDir, { recursive: true, force: true });
await mkdir(outDir, { recursive: true });

for (const file of FILES) {
  const src = join(webDir, file);
  await stat(src); // fail loudly if the web app layout changed
  await cp(src, join(outDir, file));
  console.log('copied', file);
}
for (const dir of DIRS) {
  await cp(join(webDir, dir), join(outDir, dir), { recursive: true });
  console.log('copied', dir + '/');
}

// The bridge ships next to index.html so a future
// <script src="native-bridge.js"> tag resolves inside the app bundle.
await cp(join(nativeDir, 'native-bridge.js'), join(outDir, 'native-bridge.js'));
console.log('copied native-bridge.js');
console.log('www ready at', outDir);
