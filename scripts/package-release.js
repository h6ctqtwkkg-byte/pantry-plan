// Produce a static hosting directory and a local desktop bundle.
// Only runtime assets are packaged; project notes, tests and browser data are excluded.
import { mkdir, readdir, copyFile, rm, access } from 'node:fs/promises';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const root = fileURLToPath(new URL('..', import.meta.url));
const dist = join(root, 'dist');
const releaseRoot = join(root, 'release');
const bundle = join(releaseRoot, 'Pantry Plan');
const runtimeFiles = ['index.html', 'styles.css', 'manifest.webmanifest', 'sw.js'];
const runtimeDirs = ['src', 'data', 'icons', 'assets'];
const campaignFiles = [
  'launch/index.html', 'launch/campaign.css', 'captures/2026-11-10/08-shopping-list.png',
  'launch/starter-pack/storefront-cover.png', 'launch/starter-pack/sample-recipe.png',
];

for (const name of [...runtimeFiles, ...campaignFiles]) await access(join(root, name));
await rm(dist, { recursive: true, force: true });
await rm(bundle, { recursive: true, force: true });
await mkdir(dist, { recursive: true });
await mkdir(bundle, { recursive: true });

async function copy(from, to) {
  await mkdir(dirname(to), { recursive: true });
  await copyFile(from, to);
}
async function runtimeTree(relative) {
  let entries;
  try { entries = await readdir(join(root, relative), { withFileTypes: true }); }
  catch (error) { if (error.code === 'ENOENT') return; throw error; }
  for (const entry of entries) {
    const path = join(relative, entry.name);
    if (entry.isDirectory()) await runtimeTree(path);
    else if (entry.isFile() && /\.(js|json|css|svg|png|ico|webp|woff2?)$/.test(entry.name)) {
      await copy(join(root, path), join(dist, path));
    }
  }
}
for (const name of [...runtimeFiles, ...campaignFiles]) await copy(join(root, name), join(dist, name));
for (const dir of runtimeDirs) await runtimeTree(dir);
async function cloneDist(relative = '') {
  for (const entry of await readdir(join(dist, relative), { withFileTypes: true })) {
    const path = join(relative, entry.name);
    if (entry.isDirectory()) await cloneDist(path);
    else await copy(join(dist, path), join(bundle, path));
  }
}
await cloneDist();
for (const path of ['package.json', 'START-HERE.md', 'Start Pantry Plan.command',
  'Start Pantry Plan.bat', 'scripts/serve.js', 'scripts/open-app.js']) {
  await copy(join(root, path), join(bundle, path));
}
const archive = join(root, 'Pantry Plan.zip');
await rm(archive, { force: true });
const zipped = spawnSync('zip', ['-q', '-r', archive, 'Pantry Plan'], {
  cwd: releaseRoot, encoding: 'utf8',
});
if (zipped.error || zipped.status !== 0) {
  console.error('Runtime folders are ready, but ZIP creation needs a zip executable.');
  console.error(zipped.error?.message || zipped.stderr);
  process.exitCode = 1;
} else {
  console.log(`Static hosting assets: ${dist}`);
  console.log(`Local app bundle: ${archive}`);
}
