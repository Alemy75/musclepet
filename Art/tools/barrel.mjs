// The water vessel of the lodge (plan 7): a big glass bottle with a wooden stopper.
// A wooden barrel would hide the water, so the "бочонок" of the design is drawn in glass,
// like the jar of nuts on the shelf. Three layers in the app, bottom to top:
//   1. water: a rectangle in WATER_COLOR, as high as the day's glasses, masked by barrel-water-mask;
//   2. barrel: the glass (translucent), outline, shine, twine and stopper.
// The mask and the bottle share the 120×160 viewBox, so the app scales them together.
import { PALETTE as P } from './beaver.mjs';

export const BARREL_SIZE = { width: 120, height: 160 };
/** Full water reaches WATER_TOP, empty is WATER_BOTTOM (viewBox units, 0 at the top). */
export const WATER_TOP = 56;
export const WATER_BOTTOM = 152;
export const WATER_COLOR = '#86cde6';      // the lodge window's water
export const WATER_SHINE = '#c9ecfa';

const svg = (body) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 160" width="120" height="160">${body}</svg>\n`;
const line = (w, color = P.line) =>
  ` stroke="${color}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;

const BOTTLE = 'M 47 16 L 47 34 C 47 44 16 46 16 66 L 16 134 Q 16 152 34 152 L 86 152 Q 104 152 104 134 ' +
  'L 104 66 C 104 46 73 44 73 34 L 73 16 Z';
/** Where water can be: the bottle's own silhouette, so the water meets the outline (drawn
 *  on top) with no pale gap. Water never rises above WATER_TOP, below the neck. */
const INSIDE = BOTTLE;

function bottleLayers() {
  let g = '';
  // glass: a light veil over whatever is behind (water or the lodge)
  g += `<path d="${BOTTLE}" fill="#ffffff" opacity=".32"/>`;
  // shine on the glass, kept inside the bottle
  g += `<clipPath id="bottle-clip"><path d="${BOTTLE}"/></clipPath>`;
  g += `<g clip-path="url(#bottle-clip)">` +
    `<path d="M 27 74 Q 24.5 102 27.5 130" fill="none"${line(5, '#ffffff')} opacity=".7"/>` +
    `<path d="M 33 60 Q 38 54 45 51" fill="none"${line(3, '#ffffff')} opacity=".6"/>` +
    `<path d="M 92 80 Q 94 104 92 126" fill="none"${line(2.4, '#ffffff')} opacity=".35"/>` +
    `</g>`;
  // outline over the glass edge, so colour always meets the line
  g += `<path d="${BOTTLE}" fill="none"${line(3)}/>`;
  // twine around the neck
  g += `<rect x="45" y="24" width="30" height="6" rx="3" fill="#d9b27c"${line(2)}/>`;
  g += `<path d="M 50 25.5 L 53 28.5 M 57 25.5 L 60 28.5 M 64 25.5 L 67 28.5" fill="none"${line(1.2, '#a87c4f')}/>`;
  // wooden stopper
  g += `<rect x="49" y="5" width="22" height="15" rx="4" fill="${P.log}"${line(2.5)}/>`;
  g += `<ellipse cx="60" cy="7.5" rx="8.5" ry="2" fill="${P.logEnd}" opacity=".9"/>`;
  return g;
}

/** The bottle layer of the app (layer 2). */
export function barrel() {
  return svg(bottleLayers());
}

/** Where water may be drawn (layer 1's mask): the inside, opaque on transparent. */
export function barrelWaterMask() {
  return svg(`<path d="${INSIDE}" fill="#000000"/>`);
}

/** A preview of the app's composition at `level` (0…1), for Art/placeholder/index.html. */
export function barrelPreview(level) {
  const top = WATER_BOTTOM - (WATER_BOTTOM - WATER_TOP) * Math.max(0, Math.min(1, level));
  let g = `<clipPath id="inside-${level}"><path d="${INSIDE}"/></clipPath>`;
  g += `<g clip-path="url(#inside-${level})">` +
    `<rect x="0" y="${top}" width="120" height="${160 - top}" fill="${WATER_COLOR}"/>` +
    `<rect x="0" y="${top}" width="120" height="3" fill="${WATER_SHINE}"/></g>`;
  return svg(g + bottleLayers().replace(/bottle-clip/g, `bottle-clip-${level}`));
}
