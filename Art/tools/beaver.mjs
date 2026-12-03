// Placeholder beaver art: 3 stages × 4 moods as standalone SVG.
// Same drawing as the approved mockup (docs/mockups/beaver-stages.html),
// extended with moods (docs/art-placeholder.md). No emoji, no text.

export const STAGES = ['baby', 'teen', 'adult'];
export const MOODS = ['normal', 'happy', 'sleepy', 'sad'];

export const PALETTE = {
  body: '#a86f45', light: '#cb946a', dark: '#7f4f2f', belly: '#ecc79f', muzzle: '#f5dfc6',
  tail: '#5e3f2a', hatch: '#2f1c10', nose: '#3a2419', line: '#45291a', blush: '#ff8f7a',
  stick: '#9a6a3e', log: '#c48d5a', logEnd: '#f0d2a0', logRing: '#c99a64', logBark: '#94633a',
  sparkle: '#ffd36e', sweat: '#a8e0ff', eye: '#2a1f1b',
};
const P = PALETTE;

/** Moderate muscle level chosen by the user. */
const MUSCLE = 0.55;

const HEAD = 'M 0 -42 C 22 -42 38 -34 45 -20 C 50 -10 52 -2 51 6 Q 60 9 54 14 Q 60 19 52 23 C 48 33 38 41 22 43 ' +
  'C 10 45 -10 45 -22 43 C -38 41 -48 33 -52 23 Q -60 19 -54 14 Q -60 9 -51 6 C -52 -2 -50 -10 -45 -20 C -38 -34 -22 -42 0 -42 Z';
const BELLY = 'M -24 -14 Q -18 -24 -10 -18 Q -4 -27 2 -19 Q 9 -26 14 -17 Q 21 -22 24 -13 C 31 0 33 14 30 26 ' +
  'C 26 38 14 42 0 42 C -14 42 -26 38 -30 26 C -33 14 -31 0 -24 -14 Z';
const CHEST = 'M -29 -16 Q -14 -25 0 -16 Q 14 -25 29 -16 C 33 0 33 16 29 28 C 25 38 12 42 0 42 C -12 42 -25 38 -29 28 C -33 16 -33 0 -29 -16 Z';
const TAIL = 'M 0 0 C 10 10 44 8 54 -8 C 60 -18 50 -28 38 -26 C 22 -24 10 -12 0 -6 Z';

let uid = 0;
const nid = (p) => `${p}${++uid}`;
const stroke = (w) => ` stroke="${P.line}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;

function bodyPath(m) {
  const sx = 50 + 7 * m, wx = 52 - 5 * m, a = 24 + 10 * m, b = 44 + 8 * m;
  return `M 0 -40 C ${a} -40 ${b} -34 ${sx} -18 C ${sx + 3} -6 ${wx + 2} 2 ${wx} 14 ` +
    `C ${wx - 2} 30 44 44 26 46 C 10 48 -10 48 -26 46 C -44 44 ${-(wx - 2)} 30 ${-wx} 14 ` +
    `C ${-(wx + 2)} 2 ${-(sx + 3)} -6 ${-sx} -18 C ${-b} -34 ${-a} -40 0 -40 Z`;
}

function defs() {
  const D = { blur: nid('blur'), h1: nid('h1'), h2: nid('h2') };
  D.svg = `<defs><filter id="${D.blur}" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="1.8"/></filter>` +
    `<pattern id="${D.h1}" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(40)"><path d="M0 0 V7" stroke="${P.hatch}" stroke-width="1.6"/></pattern>` +
    `<pattern id="${D.h2}" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(-40)"><path d="M0 0 V7" stroke="${P.hatch}" stroke-width="1.6"/></pattern></defs>`;
  return D;
}

// ---------- face ----------

function eyes(mood, s, es, brows) {
  const rx = 5 * es, ry = 6.2 * es, y = -13;
  let g = '';
  for (const x of [-18, 18]) {
    if (mood === 'happy') {
      g += `<path d="M ${x - 6} ${y + 2} Q ${x} ${y - 7} ${x + 6} ${y + 2}" fill="none"${stroke(2.8 / s)}/>`;
    } else if (mood === 'sleepy') {
      g += `<path d="M ${x - 6} ${y - 1} Q ${x} ${y + 4.5} ${x + 6} ${y - 1}" fill="none"${stroke(2.6 / s)}/>`;
    } else {
      g += `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${P.eye}"/>`;
      g += `<circle cx="${x + rx * 0.35}" cy="${y - ry * 0.38}" r="${rx * 0.42}" fill="#fff"/>`;
      g += `<circle cx="${x - rx * 0.32}" cy="${y + ry * 0.42}" r="${rx * 0.2}" fill="#fff" opacity=".85"/>`;
      if (mood === 'sad') {
        // a soft upper lid makes the gaze droop without tears
        const top = y - ry - 1, lidY = y - ry * 0.3;
        g += `<path d="M ${x - rx - 1.5} ${top} H ${x + rx + 1.5} V ${lidY} Q ${x} ${lidY + 2.5} ${x - rx - 1.5} ${lidY} Z" fill="${P.body}"/>`;
        g += `<path d="M ${x - rx - 1} ${lidY} Q ${x} ${lidY + 2.5} ${x + rx + 1} ${lidY}" fill="none"${stroke(2 / s)}/>`;
      }
    }
    if (mood === 'sad') {
      const inner = x < 0 ? x + 7 : x - 7, outer = x < 0 ? x - 7 : x + 7;
      g += `<path d="M ${outer} ${y - ry - 3} Q ${x} ${y - ry - 5} ${inner} ${y - ry - 9}" fill="none"${stroke(2.4 / s)}/>`;
    } else if (brows && mood !== 'sleepy') {
      g += `<path d="M ${x - 7} ${y - ry - 5} Q ${x} ${y - ry - 10} ${x + 7} ${y - ry - 6}" fill="none"${stroke(2.4 / s)}/>`;
    }
  }
  return g;
}

const MOUTHS = {
  normal: 'M 0 6 V 10 M -8 9 Q -4 13.5 0 10 Q 4 13.5 8 9',
  happy: 'M 0 6 V 10 M -11 7 Q -5.5 15 0 10 Q 5.5 15 11 7',
  sleepy: 'M 0 6 V 10 M -6 10 Q -3 11.5 0 10 Q 3 11.5 6 10',
  sad: 'M 0 6 V 10 M -7 12.5 Q -3.5 8.5 0 10 Q 3.5 8.5 7 12.5',
};
const BLUSH = { normal: 0.55, happy: 0.85, sleepy: 0.45, sad: 0.3 };

function head(D, cx, cy, s, o = {}) {
  const sw = 3 / s, c = nid('hc'), es = o.eyeScale || 1, mood = o.mood || 'normal';
  let g = `<g transform="translate(${cx} ${cy}) scale(${s})">`;
  g += `<path d="M 30 -30 C 28 -44 46 -50 52 -38 C 56 -30 50 -22 42 -22 Z" fill="${P.dark}"${stroke(sw)}/>`;
  g += `<path d="M -30 -30 C -28 -44 -46 -50 -52 -38 C -56 -30 -50 -22 -42 -22 Z" fill="${P.dark}"${stroke(sw)}/>`;
  g += `<path d="M 38 -33 C 38 -40 46 -42 48 -36 C 49 -32 46 -29 43 -29 Z" fill="${P.muzzle}" opacity=".75"/>`;
  g += `<path d="M -38 -33 C -38 -40 -46 -42 -48 -36 C -49 -32 -46 -29 -43 -29 Z" fill="${P.muzzle}" opacity=".75"/>`;
  g += `<clipPath id="${c}"><path d="${HEAD}"/></clipPath>`;
  g += `<path d="${HEAD}" fill="${P.body}"/>`;
  g += `<g clip-path="url(#${c})"><path d="M 40 -46 C 47 -10 36 26 -8 48 L 70 70 L 70 -46 Z" fill="${P.line}" opacity=".2"/>` +
    `<ellipse cx="-22" cy="-27" rx="17" ry="8" transform="rotate(-25 -22 -27)" fill="${P.light}" opacity=".75"/></g>`;
  g += `<path d="${HEAD}" fill="none"${stroke(sw)}/>`;
  g += `<path d="M -9 -39 Q -11 -52 -2 -55 Q -2 -48 2 -46 Q 4 -55 13 -54 Q 6 -48 9 -39 Z" fill="${P.body}"/>`;
  g += `<path d="M -9 -40.5 Q -11 -52 -2 -55 Q -2 -48 2 -46 Q 4 -55 13 -54 Q 6 -48 9 -40.5" fill="none"${stroke(sw)}/>`;
  g += `<path d="M -23 12 C -25 -1 -10 -5 0 -1 C 10 -5 25 -1 23 12 C 22 23 10 27 0 25 C -10 27 -22 23 -23 12 Z" fill="${P.muzzle}"/>`;
  g += `<path d="M -6 11 H 6 V 19 Q 6 22 3 22 H -3 Q -6 22 -6 19 Z" fill="#fffdf8"${stroke(1.8 / s)}/>`;
  g += `<path d="M 0 12 V 22" stroke="${P.line}" stroke-width="${1.3 / s}" opacity=".55"/>`;
  g += `<path d="M -8 -1 C -8 -7 8 -7 8 -1 C 8 3 3 6 0 6 C -3 6 -8 3 -8 -1 Z" fill="${P.nose}"/>`;
  g += `<ellipse cx="-3" cy="-3" rx="2.6" ry="1.3" fill="#fff" opacity=".55"/>`;
  g += `<path d="${MOUTHS[mood]}" fill="none" stroke="${P.nose}" stroke-width="${2 / s}" stroke-linecap="round" stroke-linejoin="round"/>`;
  for (const [x, y] of [[12, 8], [15, 3.5], [16.5, 12.5]]) {
    g += `<circle cx="${x}" cy="${y}" r="1.1" fill="${P.nose}" opacity=".45"/><circle cx="${-x}" cy="${y}" r="1.1" fill="${P.nose}" opacity=".45"/>`;
  }
  g += eyes(mood, s, es, o.brows);
  const bo = BLUSH[mood];
  g += `<ellipse cx="-33" cy="4" rx="7.5" ry="4.2" fill="${P.blush}" opacity="${bo}" filter="url(#${D.blur})"/>`;
  g += `<ellipse cx="33" cy="4" rx="7.5" ry="4.2" fill="${P.blush}" opacity="${bo}" filter="url(#${D.blur})"/>`;
  if (o.sweat) g += `<path d="M 30 -36 C 26 -28 26 -24 30 -23 C 34 -24 34 -28 30 -36 Z" fill="${P.sweat}"${stroke(1.6 / s)}/>`;
  return g + '</g>';
}

// ---------- body parts ----------

function body(cx, cy, s, m) {
  const c = nid('bc'), BP = bodyPath(m), patch = m > 0 ? CHEST : BELLY;
  let g = `<g transform="translate(${cx} ${cy}) scale(${s})"><clipPath id="${c}"><path d="${BP}"/></clipPath>` +
    `<path d="${BP}" fill="${P.body}"/><g clip-path="url(#${c})"><path d="${patch}" fill="${P.belly}"/>`;
  if (m > 0) {
    g += `<path d="M -26 -3 Q -13 5 -2 -3 M 2 -3 Q 13 5 26 -3" fill="none"${stroke(2.2 / s)} opacity="${0.22 + 0.3 * m}"/>`;
    g += `<path d="M -9 12 Q 0 14.5 9 12 M -8 22 Q 0 24.5 8 22 M 0 5 V 31" fill="none"${stroke(1.7 / s)} opacity="${0.06 + 0.26 * m}"/>`;
  }
  g += `<path d="M 44 -36 C 55 6 38 44 -8 52 L 70 70 L 70 -36 Z" fill="${P.line}" opacity=".2"/>` +
    `<ellipse cx="-30" cy="-18" rx="14" ry="7" transform="rotate(-35 -30 -18)" fill="${P.light}" opacity=".6"/></g>` +
    `<path d="${BP}" fill="none"${stroke(3 / s)}/></g>`;
  return g;
}

function foot(x, y, s, flip) {
  return `<g transform="translate(${x} ${y}) scale(${flip ? -s : s} ${s})">` +
    `<path d="M -14 0 C -14 -8 10 -10 18 -4 C 24 0 22 8 12 8 L -8 8 C -14 8 -15 4 -14 0 Z" fill="${P.dark}"${stroke(3 / s)}/>` +
    `<path d="M 6 7.5 V 3 M 13 7 V 2.5" stroke="${P.line}" stroke-width="${1.8 / s}" stroke-linecap="round" opacity=".6"/></g>`;
}

function tail(D, x, y, s, rot) {
  return `<g transform="translate(${x} ${y}) rotate(${rot}) scale(${s})">` +
    `<path d="${TAIL}" fill="${P.tail}"/>` +
    `<path d="${TAIL}" fill="url(#${D.h1})" opacity=".3"/><path d="${TAIL}" fill="url(#${D.h2})" opacity=".3"/>` +
    `<path d="M 14 -8 C 24 -16 36 -20 46 -18" stroke="#fff" stroke-width="2.5" fill="none" opacity=".18" stroke-linecap="round"/>` +
    `<path d="${TAIL}" fill="none"${stroke(3 / s)}/></g>`;
}

function paw(x, y, s, rot = 0) {
  return `<g transform="translate(${x} ${y}) rotate(${rot}) scale(${s})">` +
    `<path d="M -9 2 C -11 -8 0 -12 7 -9 C 12 -7 12 2 8 6 C 3 10 -7 9 -9 2 Z" fill="${P.dark}"${stroke(3 / s)}/>` +
    `<path d="M -3 -10 V -5 M 3 -10 V -5" stroke="${P.line}" stroke-width="${1.6 / s}" stroke-linecap="round" opacity=".6"/></g>`;
}

function woodStick(shape, highlight) {
  return `<path d="${shape}" fill="${P.stick}"${stroke(3)}/>` +
    `<path d="${highlight}" fill="none" stroke="#fff" stroke-width="1.6" stroke-linecap="round" opacity=".22"/>`;
}

/** Teen-style resting arm (left side, teen coordinates). */
function restingArmPath(m) {
  return `M 70 128 C 56 128 ${47 - 4 * m} 138 47 150 C 47 160 50 168 56 172 C 64 177 72 172 72 164 C 72 154 74 144 80 136 Z`;
}

// ---------- extras: drawn sparkles and "z z" (no emoji, no text) ----------

function sparkle(x, y, s) {
  return `<g transform="translate(${x} ${y}) scale(${s})"><path d="M 0 -7 Q 1.2 -1.2 7 0 Q 1.2 1.2 0 7 Q -1.2 1.2 -7 0 Q -1.2 -1.2 0 -7 Z" fill="${P.sparkle}"${stroke(1.6 / s)}/></g>`;
}

function zz(x, y, s) {
  return `<g transform="translate(${x} ${y}) scale(${s})"><path d="M 0 0 H 9 L 0 10 H 9" fill="none"${stroke(2.4 / s)}/></g>`;
}

// ---------- stages ----------

function baby(D, mood) {
  let s = tail(D, 118, 184, 0.62, -6);
  s += body(100, 160, 0.68, 0);
  s += foot(86, 187.5, 0.68, true) + foot(114, 187.5, 0.68, false);
  s += head(D, 100, 116, 0.86, { eyeScale: 1.12, mood });
  s += woodStick('M 74.5 161 C 90 156.6 110 156.3 127.6 152.6 Q 130.6 154 128.3 155.8 C 110 161.6 90 161.8 74.8 165.2 Q 71.4 163 74.5 161 Z',
    'M 84 160 C 96 158 108 157.6 118 156');
  s += paw(88, 161, 0.85, 8) + paw(112, 160, 0.85, -8);
  if (mood === 'happy') s += sparkle(50, 78, 1) + sparkle(150, 74, 0.8) + sparkle(152, 116, 0.6);
  if (mood === 'sleepy') s += zz(144, 70, 1) + zz(157, 57, 0.7);
  return s;
}

function teen(D, mood) {
  const mt = MUSCLE * 0.5;
  let s = tail(D, 124, 180, 0.86, -10);
  s += body(100, 153, 0.86, mt);
  s += foot(82, 186, 0.86, true) + foot(118, 186, 0.86, false);
  s += `<path d="${restingArmPath(mt)}" fill="${P.dark}"${stroke(3)}/>`;
  s += `<path d="M 118 130 C 132 ${120 - 6 * mt} 148 122 157 133 L 150 146 C 142 145 130 143 118 138 Z" fill="${P.dark}"${stroke(3)}/>`;
  s += head(D, 100, 100, 0.94, { mood });
  s += woodStick('M 146.4 193 C 148.4 150 152.8 112 158.3 72 Q 160 67.4 161.8 72 C 159.4 112 155.6 150 153.6 193 Q 150 197.4 146.4 193 Z',
    'M 152 180 C 153.4 150 156 120 159.4 86');
  s += paw(154, 140, 1.1, -15);
  if (mood === 'happy') s += sparkle(40, 56, 1) + sparkle(138, 44, 0.8);
  if (mood === 'sleepy') s += zz(140, 44, 1) + zz(152, 31, 0.7);
  return s;
}

function adultLiftingArms(m) {
  const pk = 74 - 7 * m, ux = 16 - 3 * m;
  const L = `M 58 134 C 42 130 ${ux + 8} 118 ${ux} 100 C ${ux - 6} 88 13 70 22 56 L 40 54 ` +
    `C 34 64 32 72 32 80 C 36 ${pk} 48 ${pk - 2} 56 84 L 60 100 C 62 112 62 126 58 134 Z`;
  const one = `<path d="${L}" fill="${P.dark}"${stroke(3)}/>` +
    `<path d="M ${ux + 9} 98 Q 34 91 46 94" fill="none"${stroke(2)} opacity="${0.2 + 0.3 * m}"/>` +
    `<path d="M 38 ${pk + 6} Q 44 ${pk + 3} 50 ${pk + 8}" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" opacity=".16"/>`;
  return one + `<g transform="translate(200 0) scale(-1 1)">${one}</g>`;
}

function logOverhead() {
  const c = nid('lc'), LOG = 'M 26 24 H 174 Q 187 24 187 37 Q 187 50 174 50 H 26 Q 13 50 13 37 Q 13 24 26 24 Z';
  return `<clipPath id="${c}"><path d="${LOG}"/></clipPath><path d="${LOG}" fill="${P.log}"/>` +
    `<g clip-path="url(#${c})"><rect x="0" y="42" width="200" height="12" fill="${P.line}" opacity=".2"/>` +
    `<rect x="0" y="24" width="200" height="5" fill="#fff" opacity=".15"/>` +
    `<path d="M 30 32 C 42 30 52 32 62 31 M 84 43 C 96 41 106 44 118 42 M 126 31 C 136 29 146 31 154 30 M 40 44 C 48 43 54 44 60 43" stroke="${P.logBark}" stroke-width="2" fill="none" stroke-linecap="round"/></g>` +
    `<path d="${LOG}" fill="none"${stroke(3)}/>` +
    `<ellipse cx="179" cy="37" rx="8" ry="12.5" fill="${P.logEnd}"${stroke(2.5)}/>` +
    `<ellipse cx="179" cy="37" rx="4.6" ry="7.4" fill="none" stroke="${P.logRing}" stroke-width="1.6"/><ellipse cx="179" cy="37" rx="1.6" ry="2.6" fill="${P.logRing}"/>`;
}

/** The log put down on the ground, behind the beaver (sleepy and sad adult). */
function logOnGround() {
  const c = nid('lg'), LOG = 'M 18 166 H 96 Q 105 166 105 176 Q 105 186 96 186 H 18 Q 9 186 9 176 Q 9 166 18 166 Z';
  return `<clipPath id="${c}"><path d="${LOG}"/></clipPath><path d="${LOG}" fill="${P.log}"/>` +
    `<g clip-path="url(#${c})"><rect x="0" y="180" width="200" height="8" fill="${P.line}" opacity=".2"/>` +
    `<path d="M 24 172 C 32 170.6 38 172 44 171" stroke="${P.logBark}" stroke-width="2" fill="none" stroke-linecap="round"/></g>` +
    `<path d="${LOG}" fill="none"${stroke(3)}/>` +
    `<ellipse cx="13" cy="176" rx="6" ry="9.5" fill="${P.logEnd}"${stroke(2.5)}/>` +
    `<ellipse cx="13" cy="176" rx="3.2" ry="5.4" fill="none" stroke="${P.logRing}" stroke-width="1.4"/>`;
}

function adult(D, mood) {
  let s = tail(D, 134, 176, 1, -12);
  const resting = mood === 'sleepy' || mood === 'sad';
  if (resting) {
    s += logOnGround();
    s += body(100, 146, 1, MUSCLE);
    s += foot(80, 184, 1, true) + foot(120, 184, 1, false);
    // teen resting arm mapped onto the adult body, both sides
    const toAdult = 'translate(100 146) scale(1.163) translate(-100 -153)';
    const arm = `<path d="${restingArmPath(MUSCLE)}" fill="${P.dark}"${stroke(3 / 1.163)}/>`;
    s += `<g transform="${toAdult}">${arm}</g>`;
    s += `<g transform="translate(200 0) scale(-1 1)"><g transform="${toAdult}">${arm}</g></g>`;
    s += head(D, 100, 92, 1, { mood });
    if (mood === 'sleepy') s += zz(154, 28, 1) + zz(166, 15, 0.7);
  } else {
    s += logOverhead();
    s += adultLiftingArms(MUSCLE);
    s += body(100, 146, 1, MUSCLE);
    s += foot(80, 184, 1, true) + foot(120, 184, 1, false);
    s += paw(31, 49, 1.25, -8) + paw(169, 49, 1.25, 8);
    s += head(D, 100, 92, 1, { mood, brows: true, sweat: mood === 'normal' });
    if (mood === 'happy') s += sparkle(64, 12, 1) + sparkle(136, 12, 1) + sparkle(100, 9, 0.7);
  }
  return s;
}

const DRAW = { baby, teen, adult };

/** Just the beaver's head (with its own defs), in 200×200 space. Used by the app icon. */
export function beaverHeadMarkup(cx, cy, s, mood = 'normal') {
  uid = 500;
  const D = defs();
  return D.svg + head(D, cx, cy, s, { mood, eyeScale: 1.1 });
}

/** Standalone SVG for one stage and mood. */
export function drawBeaver(stage, mood) {
  uid = 0;
  const D = defs();
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="200" height="200">${D.svg}${DRAW[stage](D, mood)}</svg>\n`;
}
