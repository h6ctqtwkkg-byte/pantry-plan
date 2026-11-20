// Generates the app icons with Node built-ins only (zlib PNG encoder, 4x supersampling).
// Run: node scripts/make-icons.js   -> icons/*.png and icons/icon.svg
import { deflateSync } from 'node:zlib';
import { mkdirSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const out = fileURLToPath(new URL('../icons/', import.meta.url));
mkdirSync(out, { recursive: true });

const FOREST = [0x23, 0x4d, 0x36];
const CREAM = [0xf6, 0xef, 0xdf];
const LEAF = [0x5f, 0x9a, 0x6a];
const CLAY = [0xc2, 0x6b, 0x43];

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
function png(size, pixel) {
  const raw = Buffer.alloc(size * (size * 4 + 1));
  const S = 4;
  for (let y = 0; y < size; y++) {
    raw[y * (size * 4 + 1)] = 0;
    for (let x = 0; x < size; x++) {
      let r = 0; let g = 0; let b = 0; let a = 0;
      for (let sy = 0; sy < S; sy++) for (let sx = 0; sx < S; sx++) {
        const c = pixel((x + (sx + 0.5) / S) / size, (y + (sy + 0.5) / S) / size);
        if (c) { r += c[0]; g += c[1]; b += c[2]; a += c[3] ?? 255; }
      }
      const o = y * (size * 4 + 1) + 1 + x * 4;
      const n = S * S;
      raw[o] = r / n; raw[o + 1] = g / n; raw[o + 2] = b / n; raw[o + 3] = a / n;
    }
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(size, 0); ihdr.writeUInt32BE(size, 4);
  ihdr[8] = 8; ihdr[9] = 6; ihdr[10] = 0; ihdr[11] = 0; ihdr[12] = 0;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

// Artwork in unit coordinates: a cream bowl (half circle + rim) with a leaf and a clay dot.
function art(u, v, inset) {
  const s = (t) => (t - 0.5) / inset + 0.5; // scale artwork toward center for maskable safe zone
  const x = s(u); const y = s(v);
  // leaf: rotated ellipse above bowl
  const lx = x - 0.56; const ly = y - 0.36; const ang = -0.6;
  const rx = lx * Math.cos(ang) - ly * Math.sin(ang); const ry = lx * Math.sin(ang) + ly * Math.cos(ang);
  if ((rx / 0.17) ** 2 + (ry / 0.075) ** 2 <= 1) return LEAF;
  // clay tomato
  if ((x - 0.38) ** 2 + (y - 0.42) ** 2 <= 0.075 ** 2) return CLAY;
  // bowl rim
  if (y >= 0.5 && y <= 0.545 && x >= 0.2 && x <= 0.8) return CREAM;
  // bowl body
  if (y > 0.545 && (x - 0.5) ** 2 + (y - 0.545) ** 2 <= 0.27 ** 2) return CREAM;
  return null;
}

function roundedBg(u, v, r) {
  const dx = Math.max(r - u, 0, u - (1 - r)); const dy = Math.max(r - v, 0, v - (1 - r));
  return dx * dx + dy * dy <= r * r;
}

const standard = (u, v) => (roundedBg(u, v, 0.2) ? (art(u, v, 1) ?? FOREST) : null);
const maskable = (u, v) => art(u, v, 0.72) ?? FOREST; // full bleed, artwork inside safe zone
const apple = (u, v) => art(u, v, 0.86) ?? FOREST; // iOS applies its own rounding

writeFileSync(`${out}icon-192.png`, png(192, standard));
writeFileSync(`${out}icon-512.png`, png(512, standard));
writeFileSync(`${out}icon-maskable-512.png`, png(512, maskable));
writeFileSync(`${out}apple-touch-icon.png`, png(180, apple));
writeFileSync(`${out}icon.svg`, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
<rect width="100" height="100" rx="20" fill="#234d36"/>
<ellipse cx="56" cy="36" rx="17" ry="7.5" transform="rotate(34 56 36)" fill="#5f9a6a"/>
<circle cx="38" cy="42" r="7.5" fill="#c26b43"/>
<rect x="20" y="50" width="60" height="4.5" fill="#f6efdf"/>
<path d="M23 54.5 A27 27 0 0 0 77 54.5 Z" fill="#f6efdf"/>
</svg>
`);
console.log('icons written to', out);
