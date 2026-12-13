// Draws grayscale metro / rapid transit maps of cities from OpenStreetMap data (© OpenStreetMap
// contributors, ODbL) via the Overpass API. Run on the PC once; output is copied to the Kindle:
//   plugins/transit/NN.png      800x540 map
//   plugins/transit/cities.txt  NN|City|Country|lines|stations
import sharp from 'sharp';
import fs from 'fs';
import path from 'path';

const OUT = process.argv[2] || "C:/Users/shkp/kindle-trmnl/build/transit-png";
const CACHE = 'C:/Users/shkp/kindle-trmnl/build/transit';
fs.mkdirSync(OUT, { recursive: true });
fs.mkdirSync(CACHE, { recursive: true });

// name, country, south, west, north, east, include S-Bahn
const CITIES = [
  ['New York', 'USA', 40.57, -74.05, 40.90, -73.75],
  ['London', 'United Kingdom', 51.43, -0.30, 51.60, 0.06],
  ['Berlin', 'Germany', 52.42, 13.22, 52.60, 13.58, true],
  ['Hong Kong', 'China', 22.26, 113.92, 22.45, 114.28],
  ['Paris', 'France', 48.79, 2.22, 48.92, 2.47],
  ['Tokyo', 'Japan', 35.60, 139.62, 35.78, 139.86],
  ['Hamburg', 'Germany', 53.50, 9.85, 53.66, 10.18, true],
  ['Seoul', 'South Korea', 37.45, 126.84, 37.66, 127.16],
  ['Singapore', 'Singapore', 1.26, 103.68, 1.46, 104.00],
  ['Madrid', 'Spain', 40.35, -3.79, 40.51, -3.58],
  ['Barcelona', 'Spain', 41.34, 2.06, 41.47, 2.25],
  ['Vienna', 'Austria', 48.14, 16.27, 48.28, 16.50],
  ['Munich', 'Germany', 48.07, 11.43, 48.22, 11.70, true],
  ['Shanghai', 'China', 31.08, 121.28, 31.36, 121.66],
  ['Mexico City', 'Mexico', 19.28, -99.24, 19.53, -99.02],
  ['Chicago', 'USA', 41.72, -87.83, 42.03, -87.58],
  ['Washington, D.C.', 'USA', 38.80, -77.20, 38.99, -76.89],
  ['Stockholm', 'Sweden', 59.26, 17.88, 59.41, 18.16],
  ['Copenhagen', 'Denmark', 55.61, 12.46, 55.73, 12.67],
  ['Amsterdam', 'Netherlands', 52.30, 4.80, 52.42, 5.00],
  ['Bengaluru', 'India', 12.86, 77.47, 13.09, 77.72],
  ['Delhi', 'India', 28.46, 77.02, 28.76, 77.36],
  ['Istanbul', 'Turkey', 40.95, 28.78, 41.13, 29.15],
  ['Milan', 'Italy', 45.41, 9.08, 45.54, 9.30],
  ['Prague', 'Czechia', 50.02, 14.30, 50.13, 14.58],
  ['Montreal', 'Canada', 45.44, -73.72, 45.60, -73.50],
  ['Toronto', 'Canada', 43.62, -79.56, 43.80, -79.26],
  ['Moscow', 'Russia', 55.60, 37.40, 55.89, 37.84],
  ['Taipei', 'Taiwan', 24.96, 121.43, 25.13, 121.64],
  ['Lisbon', 'Portugal', 38.69, -9.24, 38.80, -9.08],
];

const W = 800, H = 540, PAD = 14;
const sleep = ms => new Promise(r => setTimeout(r, ms));

async function overpass(key, q) {
  const f = path.join(CACHE, key + '.json');
  if (fs.existsSync(f)) return JSON.parse(fs.readFileSync(f, 'utf8'));
  const MIRRORS = ['https://overpass.private.coffee/api/interpreter', 'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
    'https://overpass.private.coffee/api/interpreter', 'https://overpass-api.de/api/interpreter'];
  for (let attempt = 0; attempt < 8; attempt++) {
    const url = MIRRORS[attempt % MIRRORS.length];
    try {
      const r = await fetch(url, {
        method: 'POST', body: 'data=' + encodeURIComponent(q), signal: AbortSignal.timeout(200000),
        headers: { 'Content-Type': 'application/x-www-form-urlencoded', 'User-Agent': 'kindle-dashboard-asset-generator' },
      });
      const t = await r.text();
      if (r.ok && t.startsWith('{')) { fs.writeFileSync(f, t); await sleep(3000); return JSON.parse(t); }
      console.log('  overpass', url.split('/')[2], r.status, 'retrying');
    } catch (e) { console.log('  overpass', url.split('/')[2], e.message, 'retrying'); }
    await sleep(8000);
  }
  return null;
}

const lum = hex => {
  const m = /^#?([0-9a-f]{6})$/i.exec(hex || ''); if (!m) return 0.3;
  const n = parseInt(m[1], 16); return (0.299 * (n >> 16) + 0.587 * ((n >> 8) & 255) + 0.114 * (n & 255)) / 255;
};

const qRoutes = (bb, sbahn) => `[out:json][timeout:180];(rel[route~"^(subway|light_rail|monorail)$"](${bb});${sbahn ? `rel[route=train][network~"S-Bahn"](${bb});` : ''});out geom;`;
const qWater = bb => `[out:json][timeout:180];(way[waterway=river](${bb});way[natural=coastline](${bb}););out geom;`;
// prefetch everything with 4 parallel workers
{
  const jobs = [];
  CITIES.forEach(([, , s, w, n, e, sbahn], i) => {
    const id = String(i + 1).padStart(2, '0'), bb = `${s},${w},${n},${e}`;
    jobs.push(() => overpass(`routes_${id}`, qRoutes(bb, sbahn)), () => overpass(`water_${id}`, qWater(bb)));
  });
  let next = 0;
  await Promise.all([0, 1, 2, 3].map(async () => { while (next < jobs.length) { const j = jobs[next++]; await j(); } }));
  console.log('prefetch done');
}
const list = [];
for (let i = 0; i < CITIES.length; i++) {
  const [name, country, s, w, n, e, sbahn] = CITIES[i];
  const id = String(i + 1).padStart(2, '0');
  const bb = `${s},${w},${n},${e}`;
  const routes = await overpass(`routes_${id}`, `[out:json][timeout:180];(rel[route~"^(subway|light_rail|monorail)$"](${bb});${sbahn ? `rel[route=train][network~"S-Bahn"](${bb});` : ''});out geom;`);
  if (!routes) { console.log(id, name, 'SKIPPED (no data)'); continue; }
  const water = (await overpass(`water_${id}`, `[out:json][timeout:180];(way[waterway=river](${bb});way[natural=coastline](${bb}););out geom;`)) || { elements: [] };

  // projection: equirectangular scaled by cos(lat), fit bbox to the canvas (keeping aspect)
  const k = Math.cos((s + n) / 2 * Math.PI / 180);
  const bw = (e - w) * k, bh = n - s;
  const scale = Math.min((W - 2 * PAD) / bw, (H - 2 * PAD) / bh);
  const ox = (W - bw * scale) / 2, oy = (H - bh * scale) / 2;
  const P = (lat, lon) => [ox + (lon - w) * k * scale, oy + (n - lat) * scale];
  const pathOf = geom => 'M' + geom.map(g => P(g.lat, g.lon).map(v => v.toFixed(1)).join(',')).join('L');

  let waterSvg = '';
  for (const el of water.elements) if (el.geometry) {
    const wide = el.tags && el.tags.waterway === 'river';
    waterSvg += `<path d="${pathOf(el.geometry)}" fill="none" stroke="#c8c8c8" stroke-width="${wide ? 7 : 3}" stroke-linecap="round" stroke-linejoin="round"/>`;
  }

  // group route variants by line ref so each line gets one gray tone
  const lines = new Map(); const stations = new Map();
  for (const rel of routes.elements) {
    if (rel.type !== 'relation') continue;
    const ref = (rel.tags.ref || rel.tags.name || rel.id) + '';
    if (!lines.has(ref)) lines.set(ref, { colour: rel.tags.colour, ways: [] });
    for (const m of rel.members || []) {
      if (m.type === 'way' && m.geometry && !/platform/.test(m.role || '')) lines.get(ref).ways.push(m.geometry);
      if (m.type === 'node' && /stop|station/.test(m.role || '') && m.lat) stations.set(m.ref, [m.lat, m.lon]);
    }
  }
  // grayscale tone per line: dark lines black, light lines mid gray, every other light line dashed
  const tone = [...lines.entries()].map(([ref, l], j) => {
    const L = lum(l.colour);
    const gray = L > 0.55 ? '#6a6a6a' : L > 0.35 ? '#3a3a3a' : '#000';
    return { ref, ways: l.ways, gray, dash: L > 0.55 && j % 2 ? '10 6' : '' };
  });
  let casing = '', strokes = '';
  for (const t of tone) for (const g of t.ways) {
    const d = pathOf(g);
    casing += `<path d="${d}" fill="none" stroke="#fff" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/>`;
    strokes += `<path d="${d}" fill="none" stroke="${t.gray}" stroke-width="6.5" stroke-linecap="round" stroke-linejoin="round" ${t.dash ? `stroke-dasharray="${t.dash}"` : ''}/>`;
  }
  let dots = ''; const R = stations.size > 300 ? 2.2 : stations.size > 150 ? 3 : 4;
  for (const [lat, lon] of stations.values()) {
    const [x, y] = P(lat, lon);
    if (x < 0 || y < 0 || x > W || y > H) continue;
    dots += `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${R}" fill="#fff" stroke="#000" stroke-width="1.8"/>`;
  }
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}"><rect width="100%" height="100%" fill="#fff"/>${waterSvg}${casing}${strokes}${dots}</svg>`;
  await sharp(Buffer.from(svg)).grayscale().png({ compressionLevel: 9 }).toFile(path.join(OUT, `${id}.png`));
  list.push(`${id}|${name}|${country}|${lines.size}|${stations.size}`);
  console.log(id, name, 'lines', lines.size, 'stations', stations.size);
}
fs.writeFileSync(path.join(OUT, 'cities.txt'), list.join('\n') + '\n');
