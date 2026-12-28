// node build.mjs <web folder of gymmane-selfhost 2.10.0>  ->  site/
import { createHash } from 'node:crypto';
import { cpSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { join, relative, sep } from 'node:path';
const VERSION = 10;
const here = import.meta.dirname, web = process.argv[2], out = join(here, 'site');
const drop = /(\.symbols|flutter_service_worker\.js|flutter\.js|canvaskit\/wimp.*|canvaskit\/chromium\/.*|canvaskit\/chromium)$/;
mkdirSync(out, { recursive: true });
cpSync(web, out, { recursive: true, filter: (p) => !drop.test(relative(web, p).split(sep).join('/')) });
const edit = (name, pairs) => {
  let s = readFileSync(join(out, name), 'utf8');
  for (const [a, b] of pairs) {
    const n = s.split(a).length - 1;
    if (n !== 1) throw new Error(`${name}: ${n} matches for ${a}`);
    s = s.replace(a, () => b);
  }
  writeFileSync(join(out, name), s);
};
edit('flutter_bootstrap.js', [
  ['_flutter.loader.load();', '_flutter.loader.load({ config: window.gmConfig });'],
]);
edit('index.html', [
  ['<base href="/">', '<base href="./">'],
  ['name="apple-mobile-web-app-status-bar-style" content="black-translucent"', 'name="apple-mobile-web-app-status-bar-style" content="black"'],
  ['<script src="flutter_bootstrap.js" async></script>', '<script src="boot.js"></script>'],
  ['Your workouts, routines, progress and nutrition on your own server.', 'Your workouts, routines, progress and nutrition on your phone.'],
]);
{
  const p = join(out, 'index.html'), s = readFileSync(p, 'utf8');
  const cut = s.replace(/  <script>\s*\(function \(\) \{\s*var es[\s\S]*?<\/script>\n/, () => `  <script>
    (function () {
      function done() {
        var l = document.getElementById('gm-loader');
        if (!l || l.classList.contains('gone')) return;
        l.classList.add('gone');
        setTimeout(function () { l.remove(); }, 500);
      }
      window.addEventListener('gm-ready', done);
      window.addEventListener('flutter-first-frame', function () { setTimeout(done, 7000); });
    })();
  </script>\n`);
  if (cut === s) throw new Error('index.html: loader script not found');
  writeFileSync(p, cut);
}
edit('index.html', [['<div id="gm-text"></div>', `<div id="gm-text"></div>\n    <div id="gm-v" style="position:fixed;bottom:calc(4px + env(safe-area-inset-bottom));padding:18px 40px;color:#6F6964;font-size:13px;font-weight:600">v${VERSION}</div>`]]);
edit('manifest.json', [['on your own server.', 'on your phone.']]);
const NAME = 'GymRookie';
const text = JSON.parse(readFileSync(join(here, 'src/text.json'), 'utf8'));
// The author's repository and the separate Scanner app keep their real names.
const rename = (s) => s.replace(/(?<!InlitX\/|KingMezzo\/)GymMane(?!-Scanner| Scanner|[A-Z])/g, NAME).replace(/GYMMANE-2026/g, 'GYMROOKIE-2026');
// Names of exported files. The other "gymmane-" words are markers the app looks for when it reads a file.
const FILE = 'gymmane-(?!meal|food|person|auto)';
const other = JSON.parse(readFileSync(join(here, 'src/text-other.json'), 'utf8'));
// "Made with love by InlitX" becomes the credit the license asks for, in every language.
const credit = JSON.parse(readFileSync(join(here, 'src/credit.json'), 'utf8'));
const escaped = (s) => s.replace(/[^\x20-\x7e]/g, (c) => { const n = c.charCodeAt(0); return n < 256 ? '\\x' + n.toString(16).padStart(2, '0') : '\\u' + n.toString(16).padStart(4, '0'); });
edit('main.dart.js', text);
{
  const p = join(out, 'main.dart.js');
  let s = readFileSync(p, 'utf8'), n = 0;
  for (const c of credit) for (const v of new Set([c, escaped(c)])) for (const q of ['"', "'"]) {
    const parts = s.split(q + v + q);
    n += parts.length - 1;
    s = parts.join(`${q}BASED ON GYMMANE BY${q}`);
  }
  if (n < credit.length) throw new Error(`credit: ${n} of ${credit.length}`);
  for (const [a, b] of Object.entries(other)) for (const v of new Set([a, escaped(a)])) for (const q of ['"', "'"]) s = s.split(q + v + q).join(JSON.stringify(b));
  writeFileSync(p, rename(s).replace(new RegExp(`(["'\`])${FILE}`, 'g'), '$1gymrookie-'));
}
{
  // In the WASM file the texts are import names, so that section is written again.
  const p = join(out, 'main.dart.wasm'), w = readFileSync(p);
  const leb = (at) => { let v = 0, k = 0, b; do { b = w[at++]; v += (b & 127) * 2 ** k; k += 7; } while (b & 128); return [v, at]; };
  const enc = (v) => { const o = []; do { const b = v % 128; v = Math.floor(v / 128); o.push(v ? b | 128 : b); } while (v); return Buffer.from(o); };
  const left = new Map(text), credits = new Set(credit);
  let at = 8, done = false, named = 0, credited = 0;
  while (at < w.length) {
    const start = at, id = w[at];
    const [size, body] = leb(at + 1);
    at = body + size;
    if (id !== 2) continue;
    let [count, q] = leb(body);
    const parts = [enc(count)];
    const str = () => { const [n, a] = leb(q); q = a + n; return w.subarray(a, q); };
    const type = () => { if (w[q] === 0x63 || w[q] === 0x64) q++; [, q] = leb(q); };
    const limits = () => { const f = w[q++]; [, q] = leb(q); if (f & 1) [, q] = leb(q); };
    while (count--) {
      const mod = str(), raw = str(), from = q, kind = w[q++];
      if (kind === 0) [, q] = leb(q);
      else if (kind === 1) { type(); limits(); }
      else if (kind === 2) limits();
      else if (kind === 3) { type(); q++; }
      else if (kind === 4) { q++; [, q] = leb(q); }
      else throw new Error(`wasm: import kind ${kind}`);
      let name = raw;
      if (kind === 3) {
        const old = raw.toString('utf8');
        let v = old;
        if (left.has(v)) { v = left.get(v); left.delete(old); }
        else if (credits.has(v)) { v = 'BASED ON GYMMANE BY'; credited++; }
        else if (other[v]) v = other[v];
        else v = rename(v).replace(new RegExp(`^${FILE}`), 'gymrookie-');
        if (v !== old) { name = Buffer.from(v); named++; }
      }
      parts.push(enc(mod.length), mod, enc(name.length), name, w.subarray(from, q));
    }
    if (q !== at) throw new Error('wasm: import section not read to its end');
    const b = Buffer.concat(parts);
    writeFileSync(p, Buffer.concat([w.subarray(0, start), Buffer.from([2]), enc(b.length), b, w.subarray(at)]));
    done = true;
    break;
  }
  if (!done || left.size || credited < credits.size) throw new Error(`wasm: ${[...left.keys()]} credit ${credited}`);
  console.log(named, 'wasm texts changed');
}
for (const f of ['index.html', 'manifest.json']) {
  const p = join(out, f);
  writeFileSync(p, readFileSync(p, 'utf8').replace(/GymMane(?!Loader| by InlitX)/g, NAME));
}
cpSync(join(here, 'src/img'), join(out, 'assets/assets/img'), { recursive: true });
for (const f of ['boot.js', 'license.html', 'qr.svg', 'nou.html']) cpSync(join(here, 'src', f), join(out, f));
cpSync(join(here, 'LICENSE'), join(out, 'LICENSE.txt'));
const files = {};
const walk = (d) => { for (const n of readdirSync(d).sort()) {
  const p = join(d, n);
  if (statSync(p).isDirectory()) walk(p);
  else { const r = relative(out, p).split(sep).join('/'); if (r !== 'sw.js') files[r] = createHash('sha256').update(readFileSync(p)).digest('hex').slice(0, 10); }
} };
walk(out);
writeFileSync(join(out, 'sw.js'), readFileSync(join(here, 'src/sw.js'), 'utf8').replace('__FILES__', () => JSON.stringify(files)));
console.log(Object.keys(files).length, 'files');
