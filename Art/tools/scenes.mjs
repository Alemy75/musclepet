// Placeholder scenes. The lodge is the main-screen background (portrait, 390×844 pt).
// Background lines are softer and thinner than the character's, so the beaver
// stays the brightest, most contrasted thing on screen (docs/art-placeholder.md).
import { PALETTE as P } from './beaver.mjs';

const S = {
  wallA: '#f6dcc4', wallB: '#f1d0b2', wallLine: '#ddb08b',
  stickEnd: '#f0d2a0', stickRing: '#c99a64',
  wood: '#c48d5a', woodLine: '#8a5a38',
  floor: '#f3c7a1', floorLine: '#e6b48b',
  rug: '#f3a98b', rugLine: '#c97a5e', rugInner: '#fbe0cc',
  sky: '#cdeeff', water: '#86cde6',
  glass: '#ffe7a3', glow: '#fff2c0',
  vignette: '#7a4b3a',
};

const soft = (w, color = S.woodLine) =>
  ` stroke="${color}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;

function walls() {
  // Rows of sticks following the dome, alternating two warm tones.
  const rows = [140, 205, 270, 335, 400, 465, 530];
  let g = `<rect x="0" y="0" width="390" height="560" fill="${S.wallA}"/>`;
  rows.forEach((y, i) => {
    g += `<path d="M -20 ${y} Q 195 ${y - 70} 410 ${y}" fill="none" stroke="${i % 2 ? S.wallB : S.wallA}" stroke-width="66"/>`;
  });
  rows.forEach((y) => {
    g += `<path d="M -20 ${y + 33} Q 195 ${y - 37} 410 ${y + 33}" fill="none" stroke="${S.wallLine}" stroke-width="2"/>`;
  });
  g += `<path d="M -20 ${rows[0] - 33} Q 195 ${rows[0] - 103} 410 ${rows[0] - 33}" fill="none" stroke="${S.wallLine}" stroke-width="2"/>`;
  // Stick ends peeking out at the walls.
  for (const [x, y] of [[12, 150], [378, 214], [14, 410], [376, 470], [10, 282]]) {
    g += `<circle cx="${x}" cy="${y}" r="13" fill="${S.stickEnd}"${soft(2, S.stickRing)}/>` +
      `<circle cx="${x}" cy="${y}" r="6" fill="none"${soft(1.5, S.stickRing)}/>`;
  }
  return g;
}

function windowToPond() {
  const cx = 288, cy = 232;
  let g = '<clipPath id="win"><circle cx="288" cy="232" r="50"/></clipPath>';
  g += `<circle cx="${cx}" cy="${cy}" r="64" fill="${S.wood}"${soft(3)}/>`;
  g += `<path d="M ${cx - 58} ${cy - 22} Q ${cx - 40} ${cy - 50} ${cx - 8} ${cy - 60}" fill="none" stroke="#fff" stroke-width="3" opacity=".25" stroke-linecap="round"/>`;
  g += `<g clip-path="url(#win)"><rect x="${cx - 50}" y="${cy - 50}" width="100" height="100" fill="${S.sky}"/>` +
    `<path d="M ${cx - 50} ${cy + 8} Q ${cx - 25} ${cy + 2} ${cx} ${cy + 8} T ${cx + 50} ${cy + 8} V ${cy + 50} H ${cx - 50} Z" fill="${S.water}"/>` +
    `<path d="M ${cx - 34} ${cy + 24} q 8 -4 16 0 M ${cx + 6} ${cy + 34} q 10 -5 20 0 M ${cx - 12} ${cy + 16} q 6 -3 12 0" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" opacity=".7"/>` +
    `<circle cx="${cx + 22}" cy="${cy - 26}" r="9" fill="#fff7d6"/>` +
    `<path d="M ${cx - 44} ${cy - 38} Q ${cx - 30} ${cy - 46} ${cx - 16} ${cy - 40}" fill="none" stroke="#fff" stroke-width="3" opacity=".6" stroke-linecap="round"/></g>`;
  g += `<circle cx="${cx}" cy="${cy}" r="50" fill="none"${soft(3)}/>`;
  g += `<path d="M ${cx - 50} ${cy} H ${cx + 50}" fill="none" stroke="${S.wood}" stroke-width="7"/>`;
  g += `<path d="M ${cx - 50} ${cy - 3.5} H ${cx + 50} M ${cx - 50} ${cy + 3.5} H ${cx + 50}" fill="none"${soft(1.8)}/>`;
  return g;
}

function lantern() {
  const x = 104, y = 156;
  let g = `<defs><radialGradient id="glow"><stop offset="0" stop-color="${S.glow}" stop-opacity=".9"/><stop offset="1" stop-color="${S.glow}" stop-opacity="0"/></radialGradient></defs>`;
  g += `<circle cx="${x}" cy="${y}" r="120" fill="url(#glow)"/>`;
  g += `<path d="M ${x} 0 V ${y - 34}" fill="none"${soft(2.4)}/>`;
  g += `<path d="M ${x - 14} ${y - 22} L ${x - 9} ${y - 34} H ${x + 9} L ${x + 14} ${y - 22} Z" fill="${S.wood}"${soft(2.4)}/>`;
  g += `<rect x="${x - 17}" y="${y - 22}" width="34" height="44" rx="9" fill="${S.glass}"${soft(2.4)}/>`;
  g += `<ellipse cx="${x}" cy="${y}" rx="8" ry="11" fill="#fff" opacity=".7"/>`;
  g += `<path d="M ${x - 17} ${y} H ${x + 17}" fill="none"${soft(1.6)} opacity=".5"/>`;
  g += `<rect x="${x - 12}" y="${y + 22}" width="24" height="7" rx="3.5" fill="${S.wood}"${soft(2.4)}/>`;
  return g;
}

function shelf() {
  let g = `<rect x="18" y="330" width="134" height="11" rx="5" fill="${S.wood}"${soft(2.4)}/>`;
  g += `<path d="M 40 341 L 46 356 M 130 341 L 124 356" fill="none"${soft(2.4)}/>`;
  // a glass jar of nuts
  g += `<rect x="36" y="292" width="34" height="38" rx="8" fill="#eef8ff"${soft(2.2)}/>`;
  for (const [x, y] of [[45, 320], [56, 322], [50, 311], [61, 312], [44, 303]]) {
    g += `<circle cx="${x}" cy="${y}" r="5" fill="#b5784a"${soft(1.4)}/>`;
  }
  g += `<rect x="33" y="286" width="40" height="9" rx="4" fill="${S.wood}"${soft(2.2)}/>`;
  g += `<path d="M 42 298 V 312" stroke="#fff" stroke-width="2.4" stroke-linecap="round" opacity=".7"/>`;
  // two small logs: strength trophies
  for (const [x, y] of [[92, 318], [104, 304]]) {
    g += `<path d="M ${x} ${y} H ${x + 34} V ${y + 12} H ${x} Q ${x - 6} ${y + 12} ${x - 6} ${y + 6} Q ${x - 6} ${y} ${x} ${y} Z" fill="${P.log}"${soft(2.2)}/>` +
      `<ellipse cx="${x + 34}" cy="${y + 6}" rx="4.5" ry="6" fill="${S.stickEnd}"${soft(2, S.stickRing)}/>`;
  }
  return g;
}

function floor() {
  let g = `<defs><linearGradient id="wallShadow" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${S.vignette}" stop-opacity="0"/><stop offset="1" stop-color="${S.vignette}" stop-opacity=".12"/></linearGradient></defs>`;
  g += `<rect x="0" y="470" width="390" height="70" fill="url(#wallShadow)"/>`;
  g += `<path d="M 0 540 Q 195 514 390 540 V 844 H 0 Z" fill="${S.floor}"/>`;
  g += `<path d="M 0 540 Q 195 514 390 540" fill="none" stroke="${S.floorLine}" stroke-width="3"/>`;
  for (const y of [610, 690, 780]) {
    g += `<path d="M 0 ${y} Q 195 ${y - 22} 390 ${y}" fill="none" stroke="${S.floorLine}" stroke-width="2"/>`;
  }
  // a little pile of sticks in the corner
  for (const [x1, y1, x2, y2] of [[22, 566, 92, 548], [16, 552, 80, 560], [30, 540, 96, 562]]) {
    g += `<path d="M ${x1} ${y1} L ${x2} ${y2}" fill="none" stroke="${S.woodLine}" stroke-width="10" stroke-linecap="round"/>` +
      `<path d="M ${x1} ${y1} L ${x2} ${y2}" fill="none" stroke="${P.stick}" stroke-width="6.5" stroke-linecap="round"/>`;
  }
  // round woven rug where the beaver stands
  g += `<ellipse cx="195" cy="602" rx="150" ry="36" fill="${S.rug}"${soft(2.4, S.rugLine)}/>`;
  g += `<ellipse cx="195" cy="602" rx="122" ry="26" fill="${S.rugInner}"/>`;
  g += `<ellipse cx="195" cy="602" rx="94" ry="18" fill="none" stroke="${S.rug}" stroke-width="6" opacity=".8"/>`;
  g += `<ellipse cx="195" cy="602" rx="60" ry="10" fill="none" stroke="${S.rug}" stroke-width="4" opacity=".6"/>`;
  return g;
}

function vignette() {
  return `<defs><radialGradient id="vig" cx="50%" cy="48%" r="70%"><stop offset=".6" stop-color="${S.vignette}" stop-opacity="0"/><stop offset="1" stop-color="${S.vignette}" stop-opacity=".14"/></radialGradient></defs>` +
    `<rect x="0" y="0" width="390" height="844" fill="url(#vig)"/>`;
}

export function lodge() {
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 390 844" width="390" height="844">` +
    walls() + lantern() + windowToPond() + shelf() + floor() + vignette() + '</svg>\n';
}

/** Where the beaver stands on the lodge: feet on the rug centre. */
export const LODGE_STAGE = { centerX: 195, feetY: 600 };
