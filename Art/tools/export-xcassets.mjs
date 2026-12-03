// Rebuilds App/MusclePet/Resources/Assets.xcassets from Art/placeholder.
// Every image is a single vector SVG with "preserves-vector-representation".
// Run from anywhere: node Art/tools/export-xcassets.mjs (after node Art/tools/build.mjs)
import { copyFileSync, mkdirSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { basename, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const art = join(repo, 'Art', 'placeholder');
const catalog = join(repo, 'App', 'MusclePet', 'Resources', 'Assets.xcassets');

const info = { info: { author: 'xcode', version: 1 } };
const json = (value) => `${JSON.stringify(value, null, 2)}\n`;

rmSync(catalog, { recursive: true, force: true });
mkdirSync(catalog, { recursive: true });
writeFileSync(join(catalog, 'Contents.json'), json(info));

/** Asset name → source SVG. Icons get an "icon-" prefix so they never clash with scenes. */
const sources = [
  ...readdirSync(join(art, 'beaver')).map((f) => [basename(f, '.svg'), join(art, 'beaver', f)]),
  ...readdirSync(join(art, 'icons')).filter((f) => !f.startsWith('confetti-'))
    .map((f) => [`icon-${basename(f, '.svg')}`, join(art, 'icons', f)]),
  ...readdirSync(join(art, 'icons')).filter((f) => f.startsWith('confetti-'))
    .map((f) => [basename(f, '.svg'), join(art, 'icons', f)]),
  ['lodge', join(art, 'scenes', 'lodge.svg')],
  ['palm-guide', join(art, 'illustrations', 'palm-guide.svg')],
];

for (const [name, source] of sources) {
  const set = join(catalog, `${name}.imageset`);
  mkdirSync(set);
  copyFileSync(source, join(set, `${name}.svg`));
  writeFileSync(join(set, 'Contents.json'), json({
    images: [{ filename: `${name}.svg`, idiom: 'universal' }],
    ...info,
    properties: { 'preserves-vector-representation': true },
  }));
}

console.log(`wrote ${sources.length} image sets to ${catalog}`);
