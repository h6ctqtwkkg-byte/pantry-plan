// Generates the web app icons with Node built-ins only (zlib PNG encoder, 8x8 supersampling).
// Run: node scripts/make-icons.js   -> icons/*.png and icons/icon.svg
//
// The artwork is the Pantry Plan logo from brand/: a fork set beside a plate makes the P.
// icon.svg is brand/pantry-plan-app-icon.svg with rounded corners. The PNGs are drawn from
// the same geometry, written out below: a 100-unit grid, scaled 7.2x on a 1024 canvas and
// dropped 1.5 units. If the brand file's geometry changes, change these numbers too.
import { deflateSync } from 'node:zlib';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const out = fileURLToPath(new URL('../icons/', import.meta.url));
const brandIcon = fileURLToPath(new URL('../brand/pantry-plan-app-icon.svg', import.meta.url));
mkdirSync(out, { recursive: true });

const INK = [0x1b, 0x1a, 0x17];
const CREAM = [0xff, 0xfd, 0xf8];
const SAFFRON = [0xff, 0xe5, 0x96];

const crcTable = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
const crc32 = (buf) => { let c = 0xffffffff; for (const b of buf) c = crcTable[(c ^ b) & 0xff] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
function chunk(type, data) {
  const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type), data]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
}
// pixel(u, v) returns [r, g, b] or null (transparent) for a point in the unit square.
function png(size, pixel) {
  const S = 8;
  const raw = Buffer.alloc(size * (size * 4 + 1));
  for (let y = 0; y < size; y++) {
    raw[y * (size * 4 + 1)] = 0;
    for (let x = 0; x < size; x++) {
      let r = 0; let g = 0; let b = 0; let k = 0;
      for (let sy = 0; sy < S; sy++) for (let sx = 0; sx < S; sx++) {
        const c = pixel((x + (sx + 0.5) / S) / size, (y + (sy + 0.5) / S) / size);
        if (c) { r += c[0]; g += c[1]; b += c[2]; k += 1; }
      }
      const o = y * (size * 4 + 1) + 1 + x * 4;
      if (k) { raw[o] = Math.round(r / k); raw[o + 1] = Math.round(g / k); raw[o + 2] = Math.round(b / k); }
      raw[o + 3] = Math.round((255 * k) / (S * S));
    }
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(size, 0); ihdr.writeUInt32BE(size, 4);
  ihdr[8] = 8; ihdr[9] = 6; ihdr[10] = 0; ihdr[11] = 0; ihdr[12] = 0;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

// The mark on its 100-unit grid (brand/README.md explains the rules).
const tine = 4; const slot = 2.8; const tineTop = 9; const handle = 11; const handleEnd = 91;
const plateR = 27; const rim = 11.5; const gap = 3.5; const fillet = 2.5;
const hw = (3 * tine + 2 * slot) / 2; // half the width across the tines
const hh = handle / 2;
const Rc = plateR + gap; // the fork's shoulders follow this circle, so the gap stays even
const fx = 50 - (hw + hh + gap + 2 * plateR) / 2 + hw; // fork axis; the mark is centred on the grid
const pcx = fx + hh + Rc; const pcy = tineTop + plateR; // plate centre; its top is level with the tines
const Ri = plateR - rim;
const y1 = pcy - Math.sqrt(Rc ** 2 - (pcx - (fx + hw)) ** 2); // slot bottoms
const xr = fx + hw;
const yf = pcy - Math.sqrt((Rc + fillet) ** 2 - (pcx - xr + fillet) ** 2); // the softened corner starts
const Ty = pcy + ((yf - pcy) * Rc) / (Rc + fillet); // and meets the shoulder circle

// Right edge of the fork's head at height y; the left edge mirrors it about the fork axis.
function shoulder(y) {
  if (y <= yf) return xr;
  if (y < Ty) return xr - fillet + Math.sqrt(Math.max(0, fillet ** 2 - (y - yf) ** 2));
  return pcx - Math.sqrt(Math.max(0, Rc ** 2 - (y - pcy) ** 2));
}

function inFork(x, y) {
  if (y >= pcy) { // handle, with a round end
    const end = handleEnd - hh;
    return Math.abs(x - fx) <= hh && (y <= end || (x - fx) ** 2 + (y - end) ** 2 <= hh * hh);
  }
  if (Math.abs(x - fx) > shoulder(y) - fx) return false;
  const tr = tine / 2; const sr = slot / 2; const tt = tineTop + tr; const left = fx - hw;
  if (y < tt) { // round tine tips
    for (let i = 0; i < 3; i++) if ((x - (left + i * (tine + slot) + tr)) ** 2 + (y - tt) ** 2 <= tr * tr) return true;
    return false;
  }
  for (let i = 0; i < 2; i++) { // gaps between the tines, with round bottoms
    const s = left + i * (tine + slot) + tine;
    if (x > s && x < s + slot && (y < y1 || (x - s - sr) ** 2 + (y - y1) ** 2 < sr * sr)) return false;
  }
  return true;
}

// Colour at (u, v) on the icon, or null for background. inset < 1 shrinks the mark toward the centre.
const SCALE = 7.2; const T = 512 - 50 * SCALE; const DROP = 1.5;
function art(u, v, inset) {
  const x = ((0.5 + (u - 0.5) / inset) * 1024 - T) / SCALE;
  const y = ((0.5 + (v - 0.5) / inset) * 1024 - T) / SCALE - DROP;
  const d2 = (x - pcx) ** 2 + (y - pcy) ** 2;
  if (d2 <= plateR * plateR) return d2 >= Ri * Ri ? INK : CREAM;
  return inFork(x, y) ? INK : null;
}

function rounded(u, v, r) {
  const dx = Math.max(r - u, 0, u - (1 - r)); const dy = Math.max(r - v, 0, v - (1 - r));
  return dx * dx + dy * dy <= r * r;
}

const tile = (u, v) => (rounded(u, v, 0.225) ? (art(u, v, 1) ?? SAFFRON) : null); // rounded square, clear corners
const maskable = (u, v) => art(u, v, 0.9) ?? SAFFRON; // full bleed, mark well inside the safe zone
const apple = (u, v) => art(u, v, 1) ?? SAFFRON; // full bleed; iOS rounds the corners, as for the app

writeFileSync(`${out}icon-192.png`, png(192, tile));
writeFileSync(`${out}icon-512.png`, png(512, tile));
writeFileSync(`${out}icon-maskable-512.png`, png(512, maskable));
writeFileSync(`${out}apple-touch-icon.png`, png(180, apple));

// Favicon and page logo: the brand icon with rounded corners, free to scale.
const svg = readFileSync(brandIcon, 'utf8')
  .replace(/\s*<!--[\s\S]*?-->/, '')
  .replace(' width="1024" height="1024" viewBox=', ' viewBox=')
  .replace('<rect id="background" width="1024" height="1024"', '<rect id="background" width="1024" height="1024" rx="230"');
if (!svg.includes('rx="230"') || svg.includes('<!--') || svg.includes('width="1024" height="1024" viewBox')) {
  throw new Error('brand/pantry-plan-app-icon.svg no longer has the expected shape; update make-icons.js');
}
writeFileSync(`${out}icon.svg`, svg);
console.log('icons written to', out);
