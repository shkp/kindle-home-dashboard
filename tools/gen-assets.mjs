// Generates static assets for the Kindle dashboard (run once on the PC, then copied to the Kindle):
//  - plugins/radar.png      : radar scope background for the flight tracker
//  - plugins/relief/NN.png  : contour-line relief maps, one per day (data: AWS Terrain Tiles, open data)
//  - plugins/relief/places.txt : "NN|Name|Country|lat|lon|elevation note"
import sharp from 'sharp';
import { PNG } from 'pngjs';
import { contours } from 'd3-contour';
import fs from 'fs';
import path from 'path';

const OUT = process.argv[2] || 'D:/extensions/dashboard/plugins';
fs.mkdirSync(path.join(OUT, 'relief'), { recursive: true });

// ---------- radar ----------
{
  const S = 520, c = S / 2, r = 245;
  let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${S}" height="${S}"><rect width="100%" height="100%" fill="#fff"/>`;
  for (const f of [1 / 3, 2 / 3, 1]) svg += `<circle cx="${c}" cy="${c}" r="${r * f}" fill="none" stroke="${f === 1 ? '#000' : '#888'}" stroke-width="${f === 1 ? 3 : 1.5}" ${f === 1 ? '' : 'stroke-dasharray="6 6"'}/>`;
  svg += `<line x1="${c - r}" y1="${c}" x2="${c + r}" y2="${c}" stroke="#bbb" stroke-width="1"/><line x1="${c}" y1="${c - r}" x2="${c}" y2="${c + r}" stroke="#bbb" stroke-width="1"/>`;
  for (let a = 0; a < 360; a += 30) {
    const t = a * Math.PI / 180;
    svg += `<line x1="${c + Math.sin(t) * (r - 10)}" y1="${c - Math.cos(t) * (r - 10)}" x2="${c + Math.sin(t) * r}" y2="${c - Math.cos(t) * r}" stroke="#000" stroke-width="2"/>`;
  }
  svg += '</svg>';
  await sharp(Buffer.from(svg)).grayscale().png().toFile(path.join(OUT, 'radar.png'));
}

// ---------- relief ----------
const PLACES = [
  ['Matterhorn', 'Switzerland', 45.9763, 7.6586, 13],
  ['Mount Fuji', 'Japan', 35.3606, 138.7274, 12],
  ['Richat Structure', 'Mauritania', 21.124, -11.402, 10],
  ['Bora Bora', 'French Polynesia', -16.5004, -151.7415, 12],
  ['Grand Canyon', 'USA', 36.0544, -112.1401, 12],
  ['Mount Everest', 'Nepal / China', 27.9881, 86.925, 12],
  ['Zugspitze', 'Germany', 47.4211, 10.9853, 13],
  ['Kilimanjaro', 'Tanzania', -3.0674, 37.3556, 11],
  ['Mount Rainier', 'USA', 46.8523, -121.7603, 12],
  ['Vesuvius', 'Italy', 40.8214, 14.4265, 13],
  ['Teide', 'Spain', 28.2724, -16.6425, 12],
  ['Crater Lake', 'USA', 42.9446, -122.1090, 12],
  ['Table Mountain', 'South Africa', -33.9628, 18.4098, 13],
  ['Mont Blanc', 'France / Italy', 45.8326, 6.8652, 12],
  ['Denali', 'USA', 63.0692, -151.0070, 11],
  ['Aconcagua', 'Argentina', -32.6532, -70.0109, 12],
  ['Mount Kailash', 'Tibet', 31.0675, 81.3119, 12],
  ['Nanga Parbat', 'Pakistan', 35.2375, 74.5892, 12],
  ['Ngorongoro Crater', 'Tanzania', -3.1720, 35.5876, 11],
  ['Uluru', 'Australia', -25.3444, 131.0369, 13],
  ['Etna', 'Italy', 37.7510, 14.9934, 12],
  ['Mount St. Helens', 'USA', 46.1914, -122.1956, 13],
  ['Half Dome, Yosemite', 'USA', 37.7459, -119.5332, 13],
  ['Torres del Paine', 'Chile', -50.9423, -73.4068, 12],
  ['Eiger', 'Switzerland', 46.5775, 8.0053, 13],
  ['Popocatépetl', 'Mexico', 19.0225, -98.6278, 12],
  ['Mount Kenya', 'Kenya', -0.1521, 37.3084, 12],
  ['Mauna Kea', 'Hawaii, USA', 19.8207, -155.4681, 11],
  ['Brocken, Harz', 'Germany', 51.7991, 10.6156, 13],
  ['Nilgiri Hills, Ooty', 'India', 11.4102, 76.6950, 12],
];

const TILE = 256, W = 800, H = 540;
const lon2x = (lon, z) => (lon + 180) / 360 * 2 ** z * TILE;
const lat2y = (lat, z) => (1 - Math.log(Math.tan(lat * Math.PI / 180) + 1 / Math.cos(lat * Math.PI / 180)) / Math.PI) / 2 * 2 ** z * TILE;

async function tile(z, x, y) {
  const dir = 'C:/Users/shkp/kindle-trmnl/build/tiles';
  fs.mkdirSync(dir, { recursive: true });
  const f = `${dir}/${z}_${x}_${y}.png`;
  if (!fs.existsSync(f)) {
    const r = await fetch(`https://s3.amazonaws.com/elevation-tiles-prod/terrarium/${z}/${x}/${y}.png`);
    if (!r.ok) throw new Error(`tile ${z}/${x}/${y}: ${r.status}`);
    fs.writeFileSync(f, Buffer.from(await r.arrayBuffer()));
  }
  return PNG.sync.read(fs.readFileSync(f));
}

async function elevation(lat, lon, z) {
  const cx = lon2x(lon, z), cy = lat2y(lat, z);
  const x0 = Math.floor(cx - W / 2), y0 = Math.floor(cy - H / 2);
  const grid = new Float64Array(W * H);
  const cache = new Map();
  for (let ty = Math.floor(y0 / TILE); ty <= Math.floor((y0 + H) / TILE); ty++)
    for (let tx = Math.floor(x0 / TILE); tx <= Math.floor((x0 + W) / TILE); tx++)
      cache.set(`${tx},${ty}`, await tile(z, tx, ty));
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    const px = x0 + i, py = y0 + j, t = cache.get(`${Math.floor(px / TILE)},${Math.floor(py / TILE)}`);
    const k = ((py % TILE) * TILE + (px % TILE)) * 4;
    grid[j * W + i] = t.data[k] * 256 + t.data[k + 1] + t.data[k + 2] / 256 - 32768;
  }
  return grid;
}

function smooth(g) { // light box blur so contours are not jagged
  const o = new Float64Array(g.length);
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    let s = 0, n = 0;
    for (let dj = -2; dj <= 2; dj++) for (let di = -2; di <= 2; di++) {
      const x = i + di, y = j + dj; if (x < 0 || y < 0 || x >= W || y >= H) continue; s += g[y * W + x]; n++;
    }
    o[j * W + i] = s / n;
  }
  return o;
}

const list = [];
for (let n = 0; n < PLACES.length; n++) {
  const [name, country, lat, lon, z] = PLACES[n];
  const g = smooth(await elevation(lat, lon, z));
  let min = Infinity, max = -Infinity;
  for (const v of g) { if (v < min) min = v; if (v > max) max = v; }
  const lo = Math.max(min, 0.5);
  const levels = 60, step = (max - lo) / levels;
  const thresholds = Array.from({ length: levels }, (_, i) => lo + step * (i + 0.5));
  const cs = contours().size([W, H]).smooth(true).thresholds(thresholds)(Array.from(g));
  let paths = '';
  cs.forEach((c, i) => {
    const d = c.coordinates.map(poly => poly.map(ring => 'M' + ring.map(p => p[0].toFixed(1) + ',' + p[1].toFixed(1)).join('L') + 'Z').join('')).join('');
    if (d) paths += `<path d="${d}" fill="none" stroke="#000" stroke-width="${i % 5 === 4 ? 1.8 : 0.9}"/>`;
  });
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}"><rect width="100%" height="100%" fill="#fff"/>${paths}</svg>`;
  const id = String(n + 1).padStart(2, '0');
  await sharp(Buffer.from(svg)).grayscale().png({ compressionLevel: 9 }).toFile(path.join(OUT, 'relief', `${id}.png`));
  list.push(`${id}|${name}|${country}|${lat.toFixed(3)}, ${lon.toFixed(3)}|${Math.round(max)} m highest point in view`);
  console.log(id, name, Math.round(min), Math.round(max));
}
fs.writeFileSync(path.join(OUT, 'relief', 'places.txt'), list.join('\n') + '\n');
