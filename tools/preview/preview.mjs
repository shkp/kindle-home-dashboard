// Renders drawing ops from preview.sh into an approximate 800x600 PNG using headless Edge.
// usage: node preview.mjs ops.txt out.png
import fs from 'fs';
import puppeteer from 'puppeteer-core';
const [opsFile, out] = process.argv.slice(2);
const F = 'file:///D:/extensions/dashboard/fonts/';
const GRAY = { BLACK: '#000', WHITE: '#fff', GRAY1: '#111', GRAY2: '#222', GRAY3: '#333', GRAY4: '#444', GRAY5: '#555', GRAY6: '#666', GRAY7: '#777', GRAY8: '#888', GRAY9: '#999', GRAYA: '#aaa', GRAYB: '#bbb', GRAYC: '#ccc', GRAYD: '#ddd', GRAYE: '#eee' };
const fam = s => ({ bold: 'nb', italic: 'ni', icon: 'wi' }[s] || 'nr');
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
const decode = s => s.replace(/\\(\d{3})/g, (_, o) => String.fromCharCode(parseInt(o, 8)));
let body = '';
for (const line of fs.readFileSync(opsFile, 'utf8').split('\n')) {
  if (!line) continue;
  const p = line.split('|');
  if (p[0] === 'T') body += `<div style="position:absolute;left:${p[1]}px;top:${p[2]}px;font:${p[3]}px/1.0 ${fam(p[4])};white-space:nowrap">${esc(p.slice(5).join('|'))}</div>`;
  else if (p[0] === 'W') body += '<div style="position:absolute;left:'+p[1]+'px;top:'+p[2]+'px;font:'+p[3]+'px/1.0 nb;color:#fff;white-space:nowrap">'+esc(p.slice(5).join('|'))+'</div>';
  else if (p[0] === 'P') body += `<div style="position:absolute;left:${p[1]}px;top:${p[2]}px;right:${p[6]}px;font:${p[3]}px/1.25 ${fam(p[4])}">${esc(p[5])}</div>`;
  else if (p[0] === 'C') body += `<div style="position:absolute;left:0;right:0;text-align:center;top:${p[2]}px;font:${p[3]}px/1.0 ${fam(p[4])}">${esc(p.slice(5).join('|'))}</div>`;
  else if (p[0] === 'R') body += `<div style="position:absolute;left:${p[1]}px;top:${p[2]}px;width:${p[3]}px;height:${p[4]}px;background:${GRAY[p[5]] || '#000'}"></div>`;
  else if (p[0] === 'I') body += `<img style="position:absolute;left:${p[1]}px;top:${p[2]}px" src="file:///${p[3].replace(/^\/d\//, 'D:/')}">`;
  else if (p[0] === 'F') body += `<div style="position:absolute;left:0;top:556px;width:800px;height:44px;background:#eee;font:24px nb;padding:8px 20px;box-sizing:border-box">${esc(p[1])} <span style="font:18px nr">${esc(p[2] || '')}</span></div>`;
}
const html = `<html><head><style>
@font-face{font-family:nr;src:url(${F}NotoSans-Regular.ttf)}@font-face{font-family:nb;src:url(${F}NotoSans-Bold.ttf)}
@font-face{font-family:ni;src:url(${F}NotoSans-Italic.ttf)}@font-face{font-family:wi;src:url(${F}weathericons.ttf)}
body{margin:0;width:800px;height:600px;position:relative;background:#fff;overflow:hidden}</style></head><body>${body}</body></html>`;
fs.writeFileSync(out.replace(/\.png$/, '.html'), html);
const b = await puppeteer.launch({ executablePath: 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe', headless: true, args: ['--no-sandbox', '--allow-file-access-from-files'] });
const pg = await b.newPage();
await pg.setViewport({ width: 800, height: 600 });
await pg.goto('file:///' + out.replace(/\.png$/, '.html').replace(/\\/g, '/'), { waitUntil: 'load' });
await pg.evaluate(() => document.fonts.ready);
await pg.screenshot({ path: out });
await b.close();
