// Regenerates every placeholder asset into Art/placeholder/ and the overview page.
// Run from the repo root: node Art/tools/build.mjs
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { drawBeaver, STAGES, MOODS } from './beaver.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', 'placeholder');
const write = (rel, content) => {
  const path = join(root, rel);
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, content);
};

const STAGE_LABEL = { baby: 'Малыш', teen: 'Подросток', adult: 'Взрослый' };
const MOOD_LABEL = { normal: 'Обычное', happy: 'Радуется', sleepy: 'Сонный', sad: 'Грустный' };

const svgs = {};
for (const stage of STAGES) {
  for (const mood of MOODS) {
    const svg = drawBeaver(stage, mood);
    write(`beaver/beaver-${stage}-${mood}.svg`, svg);
    svgs[`${stage}-${mood}`] = svg;
  }
}

// Images are embedded as data URIs so the overview opens anywhere, even as a
// standalone file, and each SVG keeps its own ids.
const dataUri = (svg) => `data:image/svg+xml;base64,${Buffer.from(svg).toString('base64')}`;
const rows = MOODS.map((mood) =>
  `<tr><th>${MOOD_LABEL[mood]}</th>` +
  STAGES.map((stage) => `<td><img src="${dataUri(svgs[`${stage}-${mood}`])}" alt="${STAGE_LABEL[stage]}, ${MOOD_LABEL[mood]}"></td>`).join('') +
  '</tr>').join('\n');
const files = Object.keys(svgs);

write('index.html', `<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>MusclePet: временный арт</title>
<style>
  body { margin: 0; padding: 16px; font-family: -apple-system, BlinkMacSystemFont, sans-serif; color: #3a2419; background: #fff; }
  h1 { font-size: 18px; margin: 0 0 4px; }
  p { margin: 0 0 14px; color: #7a4b3a; font-size: 14px; }
  table { border-collapse: separate; border-spacing: 8px; }
  th { font-size: 13px; text-align: right; padding-right: 6px; color: #7a4b3a; }
  thead th { text-align: center; }
  td { background: linear-gradient(#ffe9dc 0 74%, #f7c9a9 74%); border-radius: 12px; padding: 4px; }
  td img { display: block; width: 100%; max-width: 170px; height: auto; }
</style>
</head>
<body>
<h1>Бобёр: 3 стадии × 4 настроения</h1>
<p>Временный арт для разработки и виджета. Пересборка: <code>node Art/tools/build.mjs</code>.</p>
<table>
<thead><tr><th></th>${STAGES.map((s) => `<th>${STAGE_LABEL[s]}</th>`).join('')}</tr></thead>
<tbody>
${rows}
</tbody>
</table>
</body>
</html>
`);

console.log(`wrote ${files.length} beaver SVGs and index.html to ${root}`);
