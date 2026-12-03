// Placeholder illustrations: the onboarding "what is a palm" guide and the app icon draft.
// Same outline and palette as the beaver; no emoji, no text inside the art.
import { PALETTE as P, beaverHeadMarkup } from './beaver.mjs';
import { handShape, PALM_CENTER } from './icons.mjs';

const stroke = (w, color = P.line) =>
  ` stroke="${color}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;

// ---------- protein foods, drawn in the hand's 48×48 space around (0, 0), about palm-sized ----------

/** Fill, then details clipped to the shape, then the outline on top: details never cross the edge. */
const clipped = (id, shape, fill, details) =>
  `<clipPath id="${id}"><path d="${shape}"/></clipPath><path d="${shape}" fill="${fill}"/>` +
  `<g clip-path="url(#${id})">${details}</g><path d="${shape}" fill="none"${stroke(1.8)}/>`;

const FOODS = {
  meat: () => clipped('food-meat',
    'M -12 -6 C -10 -12 4 -13 10 -8 C 15 -4 14 6 8 10 C 2 14 -10 12 -13 5 C -15 1 -14 -3 -12 -6 Z', '#d9735a',
    // a band of fat just inside the top edge, clear of the outline
    `<path d="M -11.2 -4.6 C -9.2 -10 3.8 -11 9.2 -6.8" fill="none" stroke="#f6d8c8" stroke-width="3" stroke-linecap="round"/>` +
    `<path d="M -7 -2.5 L 1.5 6 M -2 -5.5 L 6.5 3" fill="none" stroke="#a94f3c" stroke-width="1.6" stroke-linecap="round" opacity=".8"/>`),
  fish: () => clipped('food-fish',
    'M -14 0 C -10 -9 6 -10 13 -4 C 15 -2 15 2 13 4 C 6 10 -10 9 -14 0 Z', '#ff9e80',
    `<path d="M -6 -9 Q -2.5 0 -6 9 M 0 -10 Q 3.5 0 0 10 M 6 -9 Q 9.5 0 6 9" fill="none" stroke="#ffe0d4" stroke-width="1.6" stroke-linecap="round"/>`),
  cottage: () => {
    // the mound's bottom follows the plate and has no outline, so it rests in the plate
    const top = 'M -10 5 C -11 0.5 -8 -2.5 -6 -3.5 C -6 -7.5 -2 -9.5 1 -8 C 4 -9.5 8 -6.5 7.5 -3 C 10.5 -1.5 11 2.5 10 5';
    return `<ellipse cx="0" cy="6" rx="14" ry="5" fill="#ffffff"${stroke(1.8)}/>` +
      `<path d="${top} Q 0 7.5 -10 5 Z" fill="#fffaf0"/>` +
      `<path d="${top}" fill="none"${stroke(1.8)}/>` +
      `<circle cx="-4" cy="-1" r="0.9" fill="#e3d3c3"/><circle cx="2" cy="-4" r="0.9" fill="#e3d3c3"/><circle cx="4.5" cy="1.5" r="0.9" fill="#e3d3c3"/><circle cx="-1" cy="3" r="0.9" fill="#e3d3c3"/>`;
  },
  eggs: () => {
    const egg = (x, y, rot) =>
      `<g transform="translate(${x} ${y}) rotate(${rot})"><ellipse rx="5" ry="6.5" fill="#fff3e0"${stroke(1.8)}/>` +
      `<ellipse cx="-1.6" cy="-2.4" rx="1.2" ry="2" fill="#fff" opacity=".9"/></g>`;
    return egg(-0.5, -5, 0) + egg(-6, 2.5, -12) + egg(5, 3, 10);
  },
};

/** Onboarding illustration: one palm portion of each protein food on a palm. 340×300. */
export function palmGuide() {
  const cells = [['meat', 85, 75], ['fish', 255, 75], ['cottage', 85, 225], ['eggs', 255, 225]];
  const k = 2.4;
  let g = '';
  for (const [food, cx, cy] of cells) {
    g += `<circle cx="${cx}" cy="${cy}" r="68" fill="#ffe9dc"/>`;
    // hand centred in its cell; the food sits on the palm, at the palm's centre
    g += `<g transform="translate(${cx - 22 * k} ${cy - 24 * k}) scale(${k})">` +
      handShape({ fill: '#f9e6d8', line: '#d9b8a3', crease: false }) +
      `<g transform="translate(${PALM_CENTER.x} ${PALM_CENTER.y})">${FOODS[food]()}</g></g>`;
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 340 300" width="340" height="300">${g}</svg>\n`;
}

/** App icon draft: the beaver's face on a warm background, full-bleed square (iOS rounds the corners). */
export function appIcon() {
  let g = '<defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">' +
    '<stop offset="0" stop-color="#ffd2b4"/><stop offset="1" stop-color="#ffab85"/></linearGradient></defs>';
  g += '<rect width="200" height="200" fill="url(#bg)"/>';
  // soft sun rays and a halo behind the head
  for (let i = 0; i < 12; i++) {
    g += `<path d="M 100 106 L ${100 + 160 * Math.cos((i * 30 - 4) * Math.PI / 180)} ${106 + 160 * Math.sin((i * 30 - 4) * Math.PI / 180)} ` +
      `L ${100 + 160 * Math.cos((i * 30 + 4) * Math.PI / 180)} ${106 + 160 * Math.sin((i * 30 + 4) * Math.PI / 180)} Z" fill="#fff" opacity=".1"/>`;
  }
  g += '<circle cx="100" cy="106" r="78" fill="#fff1e6" opacity=".75"/>';
  g += beaverHeadMarkup(100, 110, 1.32, 'normal');
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="1024" height="1024">${g}</svg>\n`;
}
