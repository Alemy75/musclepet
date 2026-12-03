// Placeholder icon set in the app's own style (docs/visual-style.md):
// same dark-brown outline, warm palette, no system emoji, no text.
import { PALETTE as P } from './beaver.mjs';

const C = {
  palm: '#ffb27f', palmEmpty: '#f7ebe0', palmEmptyLine: '#c9ab98',
  accent: '#ff8a65', paper: '#fffaf3', sun: '#ffd36e', mint: '#8fd39a', cream: '#fff4ea',
};

const svg48 = (body) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48">${body}</svg>\n`;
const svg24 = (body) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">${body}</svg>\n`;
const stroke = (w, color = P.line) =>
  ` stroke="${color}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;

// ---------- palm portion ----------
// Fingers are round-capped strokes. An outline layer (wider, dark) under a fill
// layer gives one cohesive silhouette instead of stacked shapes.
// The pinky sits flush with the palm's right side and reaches down into the palm,
// covering its rounded corner, so the right edge is one straight line.
const FINGERS = [[16, 23, 16, 10], [21.5, 23, 21.5, 7.5], [27, 23, 27, 9], [31.7, 34, 31.7, 13.5]];
const THUMB = [15, 31, 8.5, 23.5];
const PALM_RECT = 'x="12.5" y="19" width="22" height="22" rx="8"';

/** The open hand in 48×48 space. The palm itself (without fingers) is centred at (23.5, 30), 22×22. */
export function handShape({ fill, line, crease = true, shine = false }) {
  const lines = [...FINGERS, THUMB]
    .map(([x1, y1, x2, y2]) => `M ${x1} ${y1} L ${x2} ${y2}`).join(' ');
  let g = '';
  g += `<path d="${lines}" fill="none"${stroke(8.8, line)}/>`;
  g += `<rect ${PALM_RECT} fill="${line}"${stroke(3.2, line)}/>`;
  g += `<path d="${lines}" fill="none"${stroke(5.6, fill)}/>`;
  g += `<rect ${PALM_RECT} fill="${fill}"/>`;
  g += `<path d="M 18.75 12 V 21 M 24.25 10.5 V 21 M 29.35 13 V 21" fill="none"${stroke(1.4, line)} opacity=".6"/>`;
  if (crease) g += `<path d="M 17 33 Q 23 36.5 30 31" fill="none"${stroke(1.4, line)} opacity=".35"/>`;
  if (shine) g += `<ellipse cx="18" cy="27" rx="2.6" ry="4.5" fill="#fff" opacity=".35"/>`;
  return g;
}
export const PALM_CENTER = { x: 23.5, y: 30 };

function palm(full) {
  return svg48(handShape(full
    ? { fill: C.palm, line: P.line, shine: true }
    : { fill: C.palmEmpty, line: C.palmEmptyLine }));
}

// ---------- strength day: a log with growth rings ----------
// In the beaver's world the log is the symbol of strength (the adult lifts it
// like a barbell) and later the building block of the house.
function strengthDay() {
  const body = 'M 12 15 H 37 V 35 H 12 Q 4.5 35 4.5 25 Q 4.5 15 12 15 Z';
  let g = '<g transform="rotate(-14 24 25)">';
  g += `<clipPath id="sd-clip"><path d="${body}"/></clipPath>`;
  g += `<path d="${body}" fill="${P.log}"/>`;
  g += `<g clip-path="url(#sd-clip)"><rect x="0" y="30" width="48" height="6" fill="${P.line}" opacity=".2"/>` +
    `<rect x="0" y="15" width="48" height="3" fill="#fff" opacity=".2"/></g>`;
  g += `<path d="M 10.5 21.5 C 16 20 21 21.5 26 20.5 M 13 29 C 18.5 28 23.5 29.5 29 28.5" fill="none" stroke="${P.logBark}" stroke-width="1.8" stroke-linecap="round"/>`;
  g += `<path d="${body}" fill="none"${stroke(2.5)}/>`;
  g += `<ellipse cx="37" cy="25" rx="7" ry="10" fill="${P.logEnd}"${stroke(2.5)}/>`;
  g += `<ellipse cx="37" cy="25" rx="4" ry="6" fill="none" stroke="${P.logRing}" stroke-width="1.6"/>`;
  g += `<ellipse cx="37" cy="25" rx="1.5" ry="2.3" fill="${P.logRing}"/>`;
  g += '</g>';
  return svg48(g);
}

// ---------- calendar ----------
function calendar() {
  const page = 'M 13 10 H 35 Q 41 10 41 16 V 36 Q 41 42 35 42 H 13 Q 7 42 7 36 V 16 Q 7 10 13 10 Z';
  let g = `<path d="${page}" fill="${C.paper}"/>`;
  g += `<path d="M 7 16 Q 7 10 13 10 H 35 Q 41 10 41 16 V 19 H 7 Z" fill="${C.accent}"/>`;
  g += `<path d="${page}" fill="none"${stroke(2.5)}/>`;
  g += `<path d="M 7 19 H 41" fill="none"${stroke(2)}/>`;
  for (const x of [15, 33]) g += `<rect x="${x - 2}" y="6" width="4" height="8" rx="2" fill="${P.dark}"${stroke(2)}/>`;
  for (const [x, y] of [[15, 26], [24, 26], [33, 26], [15, 34], [24, 34]]) {
    g += `<circle cx="${x}" cy="${y}" r="2.3" fill="${P.line}" opacity=".3"/>`;
  }
  g += `<circle cx="33" cy="34" r="3.4" fill="${C.accent}"${stroke(1.6)}/>`;
  return svg48(g);
}

// ---------- undo ----------
function undo() {
  const shaft = 'M 34 35 C 41 27 36 14 25 14 L 17 14';
  let g = `<path d="${shaft}" fill="none"${stroke(9.5)}/>`;
  g += `<path d="${shaft}" fill="none"${stroke(5, C.accent)}/>`;
  g += `<path d="M 19 6.5 L 8.5 14 L 19 21.5 Z" fill="${C.accent}"${stroke(2.5)}/>`;
  g += `<path d="M 27 17.5 C 32 18 34.5 22 33.5 26" fill="none" stroke="#fff" stroke-width="1.6" stroke-linecap="round" opacity=".45"/>`;
  return svg48(g);
}

// ---------- reminder bell ----------
function reminder() {
  let g = `<circle cx="24" cy="39.5" r="3.6" fill="${P.dark}"${stroke(2.2)}/>`;
  g += `<path d="M 24 8 C 15.5 8 12.5 15 12.5 22 V 29.5 L 8.5 34.5 V 37 H 39.5 V 34.5 L 35.5 29.5 V 22 C 35.5 15 32.5 8 24 8 Z" fill="${C.sun}"${stroke(2.5)}/>`;
  g += `<circle cx="24" cy="6.5" r="2.4" fill="${C.sun}"${stroke(2)}/>`;
  g += `<path d="M 17.5 15 Q 15.8 19.5 16.5 24.5" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" opacity=".55"/>`;
  return svg48(g);
}

// ---------- glass of water (plan 7) ----------
// A tapered glass. Full: water from just under the rim, its surface a lighter band,
// everything clipped to the glass so colour meets the outline. Empty: pale, light outline,
// like the empty palm.
const GLASS = 'M 12 9 L 15.2 37.5 Q 15.6 40 18 40 L 30 40 Q 32.4 40 32.8 37.5 L 36 9 Z';
const WATER = { fill: '#86cde6', shine: '#c9ecfa' };

function glass(full) {
  const id = full ? 'glass-full-clip' : 'glass-empty-clip';
  const outline = full ? P.line : C.palmEmptyLine;
  let g = `<clipPath id="${id}"><path d="${GLASS}"/></clipPath>`;
  g += `<path d="${GLASS}" fill="${full ? '#f4fbfe' : '#f3f8fa'}"/>`;
  g += `<g clip-path="url(#${id})">`;
  if (full) {
    g += `<rect x="0" y="15" width="48" height="30" fill="${WATER.fill}"/>`;
    g += `<rect x="0" y="15" width="48" height="2.4" fill="${WATER.shine}"/>`;
  }
  g += `<path d="M 16.2 13 L 18.3 35" fill="none"${stroke(2.2, '#ffffff')} opacity="${full ? '.7' : '.5'}"/>`;
  g += '</g>';
  g += `<path d="${GLASS}" fill="none"${stroke(2.5, outline)}/>`;
  return svg48(g);
}

// ---------- check badge ----------
function check() {
  const tick = 'M 15.5 24.5 L 21.5 30.5 L 32.5 18';
  let g = `<circle cx="24" cy="24" r="17" fill="${C.mint}"${stroke(2.5)}/>`;
  g += `<path d="M 13 16 Q 16 10.5 22 9.5" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" opacity=".45"/>`;
  g += `<path d="${tick}" fill="none"${stroke(7.5)}/>`;
  g += `<path d="${tick}" fill="none"${stroke(4, '#fff')}/>`;
  return svg48(g);
}

// ---------- confetti pieces (24×24) ----------
const confetti = {
  'confetti-strip': svg24(`<rect x="8.5" y="4" width="7" height="16" rx="2.5" transform="rotate(25 12 12)" fill="${C.accent}"${stroke(1.6)}/>`),
  'confetti-dot': svg24(`<circle cx="12" cy="12" r="5.5" fill="${C.sun}"${stroke(1.6)}/>`),
  'confetti-triangle': svg24(`<path d="M 12 5 L 19 18 H 5 Z" fill="${C.mint}"${stroke(1.6)}/>`),
  'confetti-chip': svg24(`<path d="M 5 10 L 14 5.5 L 19.5 11 L 16 18.5 L 7 17 Z" fill="${P.log}"${stroke(1.6)}/>` +
    `<path d="M 8.5 12 Q 12 10.5 16 12.5" fill="none" stroke="${P.logBark}" stroke-width="1.3" stroke-linecap="round"/>`),
  'confetti-sparkle': svg24(`<path d="M 12 4 Q 13.4 10.6 20 12 Q 13.4 13.4 12 20 Q 10.6 13.4 4 12 Q 10.6 10.6 12 4 Z" fill="${C.sun}"${stroke(1.6)}/>`),
};

/** name → standalone SVG. */
export const ICONS = {
  'palm-full': palm(true),
  'palm-empty': palm(false),
  'strength-day': strengthDay(),
  calendar: calendar(),
  undo: undo(),
  reminder: reminder(),
  check: check(),
  'glass-full': glass(true),
  'glass-empty': glass(false),
  ...confetti,
};

export const ICON_LABELS = {
  'palm-full': 'Ладонь, записана',
  'palm-empty': 'Ладонь, пусто',
  'strength-day': 'День силы',
  calendar: 'Календарь',
  undo: 'Отменить',
  reminder: 'Напоминание',
  check: 'Готово',
  'glass-full': 'Стакан воды, выпит',
  'glass-empty': 'Стакан воды, пусто',
  'confetti-strip': 'Конфетти: полоска',
  'confetti-dot': 'Конфетти: кружок',
  'confetti-triangle': 'Конфетти: треугольник',
  'confetti-chip': 'Конфетти: щепка',
  'confetti-sparkle': 'Конфетти: искорка',
};
