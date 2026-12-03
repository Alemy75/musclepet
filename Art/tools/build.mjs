// Regenerates every placeholder asset into Art/placeholder/ and the overview page.
// Run from the repo root: node Art/tools/build.mjs
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { drawBeaver, STAGES, MOODS } from './beaver.mjs';
import { ICONS, ICON_LABELS } from './icons.mjs';
import { lodge, LODGE_STAGE } from './scenes.mjs';
import { palmGuide, appIcon } from './illustrations.mjs';
import { barrel, barrelWaterMask, barrelPreview } from './barrel.mjs';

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

for (const [name, svg] of Object.entries(ICONS)) write(`icons/${name}.svg`, svg);
// Each icon at app sizes (64, 32, 20 pt) on the panel colour it will sit on.
const iconCards = Object.entries(ICONS).map(([name, svg]) =>
  `<figure><div class="sizes">${[64, 32, 20].map((px) => `<img src="${dataUri(svg)}" width="${px}" height="${px}" alt="">`).join('')}</div>` +
  `<figcaption>${ICON_LABELS[name]}<br><code>${name}</code></figcaption></figure>`).join('\n');

const lodgeSvg = lodge();
write('scenes/lodge.svg', lodgeSvg);
const palmGuideSvg = palmGuide();
write('illustrations/palm-guide.svg', palmGuideSvg);
const appIconSvg = appIcon();
write('app-icon/app-icon-1024.svg', appIconSvg);
write('objects/barrel.svg', barrel());
write('objects/barrel-water-mask.svg', barrelWaterMask());
const barrelLevels = [0, 0.5, 1].map((level) =>
  `<figure><img src="${dataUri(barrelPreview(level))}" width="120" height="160" alt=""><figcaption>${Math.round(level * 100)}%</figcaption></figure>`).join('');

// Main-screen preview: lodge + beaver + HUD + palm panel, scaled from 390×844 pt.
// Interface text is HTML, never part of the art.
const k = 300 / 390;
const beaverPt = 260;
const beaverTop = LODGE_STAGE.feetY - beaverPt * (192 / 200);
const palmsRow = [true, true, true, false]
  .map((full) => `<img src="${dataUri(ICONS[full ? 'palm-full' : 'palm-empty'])}" width="34" height="34" alt="">`).join('');
const phone = (stage, mood, palmsText) => `<div class="phone">
  <img class="bg" src="${dataUri(lodgeSvg)}" alt="">
  <div class="hud"><span><img src="${dataUri(ICONS.calendar)}" width="22" height="22" alt=""></span><span>Бобби · 12 <img src="${dataUri(ICONS['strength-day'])}" width="22" height="22" alt=""></span></div>
  <img class="beaver" src="${dataUri(svgs[`${stage}-${mood}`])}" alt="" style="left:${(LODGE_STAGE.centerX - beaverPt / 2) * k}px;top:${beaverTop * k}px;width:${beaverPt * k}px">
  <div class="panel"><div class="palms">${palmsRow}</div><div class="goal">${palmsText}</div><div class="btn">+ ладонь</div></div>
</div>`;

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
  h2 { font-size: 16px; margin: 24px 0 4px; }
  .icons { display: flex; flex-wrap: wrap; gap: 10px; }
  figure { margin: 0; padding: 10px; background: #fff; border: 1px solid #f1dccd; border-radius: 12px; width: 150px; }
  .sizes { display: flex; align-items: flex-end; gap: 8px; min-height: 64px; }
  figcaption { margin-top: 6px; font-size: 12px; color: #7a4b3a; }
  figcaption code { font-size: 11px; color: #a07a66; }
  .scenes { display: flex; flex-wrap: wrap; gap: 18px; align-items: flex-start; }
  .lodge-alone { width: 300px; border-radius: 16px; border: 1px solid #f1dccd; display: block; }
  .phone { position: relative; width: 300px; height: 649px; border: 8px solid #111; border-radius: 44px; overflow: hidden; }
  .phone .bg { position: absolute; inset: 0; width: 100%; height: 100%; }
  .phone .beaver { position: absolute; height: auto; }
  .phone .hud { position: absolute; top: 44px; left: 14px; right: 14px; display: flex; justify-content: space-between; }
  .phone .hud span { display: flex; align-items: center; gap: 4px; background: #fff; border-radius: 20px; padding: 4px 10px; font: 700 13px -apple-system, sans-serif; color: #7a4b3a; }
  .phone .panel { position: absolute; left: 14px; right: 14px; bottom: 18px; background: #fff; border-radius: 22px; padding: 12px; text-align: center; box-shadow: 0 2px 0 rgba(122,75,58,.12); }
  .phone .palms { display: flex; justify-content: center; gap: 4px; }
  .phone .goal { font: 600 13px -apple-system, sans-serif; color: #7a4b3a; margin: 6px 0 10px; }
  .phone .btn { background: #ff8a65; color: #fff; border-radius: 14px; padding: 11px; font: 700 15px -apple-system, sans-serif; }
  .guide { width: 340px; max-width: 100%; display: block; background: #fff; border: 1px solid #f1dccd; border-radius: 16px; }
  .app-icons { display: flex; align-items: flex-end; gap: 16px; }
  .app-icons img { border-radius: 22.37%; box-shadow: 0 1px 3px rgba(0,0,0,.15); }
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
<h2>Хатка и главный экран</h2>
<p>Фон отдельно и превью главного экрана. Подписи и кнопка — интерфейс, не часть картинки.</p>
<div class="scenes">
<img class="lodge-alone" src="${dataUri(lodgeSvg)}" alt="Хатка">
${phone('adult', 'normal', '3 из 4 ладоней')}
${phone('baby', 'happy', '3 из 4 ладоней')}
</div>
<h2>Вода в хатке</h2>
<p>Бутыль с водой: в приложении вода — отдельный слой под стеклом, высота по выпитым стаканам.</p>
<div class="scenes" style="background:#f6dcc4;padding:16px;border-radius:16px">${barrelLevels}</div>
<h2>«Что такое ладонь»</h2>
<p>Для экрана знакомства: порция размером с ладонь — мясо, рыба, творог, три яйца. Подписи — в интерфейсе.</p>
<img class="guide" src="${dataUri(palmGuideSvg)}" alt="Порции размером с ладонь">
<h2>Иконка приложения (черновик)</h2>
<p>Размеры 180, 60 и 40 точек, со скруглением, как на экране «Домой».</p>
<div class="app-icons">${[180, 60, 40].map((px) => `<img src="${dataUri(appIconSvg)}" width="${px}" height="${px}" alt="">`).join('')}</div>
<h2>Иконки</h2>
<p>Размеры 64, 32 и 20 точек: так они будут выглядеть в интерфейсе.</p>
<div class="icons">
${iconCards}
</div>
</body>
</html>
`);

console.log(`wrote ${files.length} beaver SVGs, ${Object.keys(ICONS).length} icons and index.html to ${root}`);
