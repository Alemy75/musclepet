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

// Dome rows: every boundary is the same curve shifted down, so a band is the
// exact area between two boundaries and its colour always meets its lines.
const ROW_BOUNDS = [107.5, 172.5, 237.5, 302.5, 367.5, 432.5, 497.5, 562.5];
const DOME_LIFT = 70;
const domeCurve = (y) => `M -20 ${y} Q 195 ${y - DOME_LIFT} 410 ${y}`;
/** Height of a dome curve above its ends at x = 12 or x = 378 (t ≈ 0.075 on the curve). */
const EDGE_LIFT = 2 * 0.075 * 0.925 * DOME_LIFT;

function walls() {
  let g = `<rect x="0" y="0" width="390" height="570" fill="${S.wallA}"/>`;
  for (let i = 0; i + 1 < ROW_BOUNDS.length; i++) {
    const top = ROW_BOUNDS[i], bottom = ROW_BOUNDS[i + 1];
    g += `<path d="${domeCurve(top)} L 410 ${bottom} Q 195 ${bottom - DOME_LIFT} -20 ${bottom} Z" fill="${i % 2 ? S.wallB : S.wallA}"/>`;
  }
  for (const y of ROW_BOUNDS) {
    g += `<path d="${domeCurve(y)}" fill="none" stroke="${S.wallLine}" stroke-width="2"/>`;
  }
  // Stick ends peeking out at the walls, centred in their row.
  const rowCentre = (i) => (ROW_BOUNDS[i] + ROW_BOUNDS[i + 1]) / 2 - EDGE_LIFT;
  for (const [x, row] of [[12, 0], [12, 2], [12, 5], [378, 1], [378, 4]]) {
    const y = rowCentre(row);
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
  // Everything behind the glass, including the crossbar, is clipped to the opening,
  // so the ring outline drawn afterwards stays unbroken.
  g += `<g clip-path="url(#win)"><rect x="${cx - 50}" y="${cy - 50}" width="100" height="100" fill="${S.sky}"/>` +
    `<path d="M ${cx - 50} ${cy + 8} Q ${cx - 25} ${cy + 2} ${cx} ${cy + 8} T ${cx + 50} ${cy + 8} V ${cy + 50} H ${cx - 50} Z" fill="${S.water}"/>` +
    `<path d="M ${cx - 34} ${cy + 24} q 8 -4 16 0 M ${cx + 6} ${cy + 34} q 10 -5 20 0 M ${cx - 12} ${cy + 16} q 6 -3 12 0" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" opacity=".7"/>` +
    `<circle cx="${cx + 22}" cy="${cy - 26}" r="9" fill="#fff7d6"/>` +
    `<path d="M ${cx - 44} ${cy - 38} Q ${cx - 30} ${cy - 46} ${cx - 16} ${cy - 40}" fill="none" stroke="#fff" stroke-width="3" opacity=".6" stroke-linecap="round"/>` +
    `<rect x="${cx - 55}" y="${cy - 3.5}" width="110" height="7" fill="${S.wood}"/>` +
    `<path d="M ${cx - 55} ${cy - 3.5} H ${cx + 55} M ${cx - 55} ${cy + 3.5} H ${cx + 55}" fill="none"${soft(1.8)}/></g>`;
  g += `<circle cx="${cx}" cy="${cy}" r="50" fill="none"${soft(3)}/>`;
  return g;
}

function lantern() {
  const x = 104, y = 156;
  let g = `<defs><radialGradient id="glow"><stop offset="0" stop-color="${S.glow}" stop-opacity=".9"/><stop offset="1" stop-color="${S.glow}" stop-opacity="0"/></radialGradient></defs>`;
  g += `<circle cx="${x}" cy="${y}" r="120" fill="url(#glow)"/>`;
  g += `<path d="M ${x} 0 V ${y - 34}" fill="none"${soft(2.4)}/>`;
  g += `<path d="M ${x - 14} ${y - 22} L ${x - 9} ${y - 34} H ${x + 9} L ${x + 14} ${y - 22} Z" fill="${S.wood}"${soft(2.4)}/>`;
  g += `<rect x="${x - 17}" y="${y - 22}" width="34" height="44" rx="9" fill="${S.glass}"${soft(2.4)}/>`;
  // the highlight sits in the upper pane, clear of the frame bar
  g += `<ellipse cx="${x - 3}" cy="${y - 10}" rx="4.5" ry="7" fill="#fff" opacity=".7"/>`;
  g += `<path d="M ${x - 17} ${y} H ${x + 17}" fill="none"${soft(1.6)} opacity=".5"/>`;
  g += `<rect x="${x - 12}" y="${y + 22}" width="24" height="7" rx="3.5" fill="${S.wood}"${soft(2.4)}/>`;
  return g;
}

function shelf() {
  // wooden corbels first, so the plank covers their tops and they read as attached
  let g = '';
  for (const x of [36, 122]) {
    g += `<path d="M ${x} 336 H ${x + 12} V 348 Q ${x + 12} 356 ${x + 6} 356 Q ${x} 356 ${x} 348 Z" fill="${S.wood}"${soft(2.2)}/>`;
  }
  g += `<rect x="18" y="330" width="134" height="11" rx="5" fill="${S.wood}"${soft(2.4)}/>`;
  // a glass jar of nuts: every nut stays inside the glass, the shine stays clear of them
  g += `<rect x="36" y="292" width="34" height="38" rx="8" fill="#eef8ff"${soft(2.2)}/>`;
  for (const [x, y] of [[48, 323.5], [58.5, 323.5], [46.5, 314], [56.5, 314.5], [62.5, 315], [52, 305.5]]) {
    g += `<circle cx="${x}" cy="${y}" r="4.6" fill="#b5784a"${soft(1.4)}/>`;
  }
  g += `<path d="M 40.5 298 V 307" stroke="#fff" stroke-width="2.4" stroke-linecap="round" opacity=".8"/>`;
  g += `<rect x="33" y="286" width="40" height="9" rx="4" fill="${S.wood}"${soft(2.2)}/>`;
  // two small logs: strength trophies, the shorter one resting fully on the longer
  const log = (x, y, len) =>
    `<path d="M ${x} ${y} H ${x + len} V ${y + 12} H ${x} Q ${x - 6} ${y + 12} ${x - 6} ${y + 6} Q ${x - 6} ${y} ${x} ${y} Z" fill="${P.log}"${soft(2.2)}/>` +
    `<ellipse cx="${x + len}" cy="${y + 6}" rx="4.5" ry="6" fill="${S.stickEnd}"${soft(2, S.stickRing)}/>`;
  g += log(92, 318, 34) + log(100, 306, 22);
  return g;
}

function floor() {
  // a soft shadow at the foot of the wall that follows the floor's curve
  let g = `<defs><linearGradient id="wallShadow" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${S.vignette}" stop-opacity="0"/><stop offset="1" stop-color="${S.vignette}" stop-opacity=".08"/></linearGradient></defs>`;
  g += `<path d="M 0 506 Q 195 480 390 506 V 540 Q 195 514 0 540 Z" fill="url(#wallShadow)"/>`;
  g += `<path d="M 0 540 Q 195 514 390 540 V 844 H 0 Z" fill="${S.floor}"/>`;
  g += `<path d="M 0 540 Q 195 514 390 540" fill="none" stroke="${S.floorLine}" stroke-width="3"/>`;
  for (const y of [610, 690, 780]) {
    g += `<path d="M 0 ${y} Q 195 ${y - 22} 390 ${y}" fill="none" stroke="${S.floorLine}" stroke-width="2"/>`;
  }
  // a little pile of sticks in the corner, resting on a soft contact shadow
  g += `<ellipse cx="56" cy="566" rx="48" ry="7" fill="${S.vignette}" opacity=".13"/>`;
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
