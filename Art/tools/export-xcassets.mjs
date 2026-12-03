// Rebuilds App/MusclePet/Resources/Assets.xcassets and the widget's
// App/MusclePetWidget/Assets.xcassets (12 beavers and the two palms) from Art/placeholder.
// Every image is a single vector SVG with "preserves-vector-representation".
// Run from anywhere: node Art/tools/export-xcassets.mjs (after node Art/tools/build.mjs)
import { copyFileSync, mkdirSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { basename, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const art = join(repo, 'Art', 'placeholder');
const appCatalog = join(repo, 'App', 'MusclePet', 'Resources', 'Assets.xcassets');
const widgetCatalog = join(repo, 'App', 'MusclePetWidget', 'Assets.xcassets');

const info = { info: { author: 'xcode', version: 1 } };
const json = (value) => `${JSON.stringify(value, null, 2)}\n`;

/** Asset name → source SVG. Icons get an "icon-" prefix so they never clash with scenes. */
const sources = [
  ...readdirSync(join(art, 'beaver')).map((f) => [basename(f, '.svg'), join(art, 'beaver', f)]),
  ...readdirSync(join(art, 'icons')).filter((f) => !f.startsWith('confetti-'))
    .map((f) => [`icon-${basename(f, '.svg')}`, join(art, 'icons', f)]),
  ...readdirSync(join(art, 'icons')).filter((f) => f.startsWith('confetti-'))
    .map((f) => [basename(f, '.svg'), join(art, 'icons', f)]),
  ['lodge', join(art, 'scenes', 'lodge.svg')],
  ['palm-guide', join(art, 'illustrations', 'palm-guide.svg')],
  ['barrel', join(art, 'objects', 'barrel.svg')],
  ['barrel-water-mask', join(art, 'objects', 'barrel-water-mask.svg')],
];

function writeCatalog(catalog, entries) {
  rmSync(catalog, { recursive: true, force: true });
  mkdirSync(catalog, { recursive: true });
  writeFileSync(join(catalog, 'Contents.json'), json(info));
  for (const [name, source] of entries) {
    const set = join(catalog, `${name}.imageset`);
    mkdirSync(set);
    copyFileSync(source, join(set, `${name}.svg`));
    writeFileSync(join(set, 'Contents.json'), json({
      images: [{ filename: `${name}.svg`, idiom: 'universal' }],
      ...info,
      properties: { 'preserves-vector-representation': true },
    }));
  }
  console.log(`wrote ${entries.length} image sets to ${catalog}`);
}

writeCatalog(appCatalog, sources);

// The app icon: one opaque 1024 px PNG (Art/tools/app-icon-png.sh renders it from the SVG).
const iconSet = join(appCatalog, 'AppIcon.appiconset');
mkdirSync(iconSet);
copyFileSync(join(art, 'app-icon', 'app-icon-1024.png'), join(iconSet, 'AppIcon.png'));
writeFileSync(join(iconSet, 'Contents.json'), json({
  images: [{ filename: 'AppIcon.png', idiom: 'universal', platform: 'ios', size: '1024x1024' }],
  ...info,
}));
console.log(`wrote the app icon to ${iconSet}`);
writeCatalog(widgetCatalog, sources.filter(([name]) =>
  name.startsWith('beaver-') || ['icon-palm-full', 'icon-palm-empty', 'icon-glass-full', 'icon-glass-empty'].includes(name)));
