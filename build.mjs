// node build.mjs <web folder of gymmane-selfhost 2.10.0>  ->  site/
import { createHash } from 'node:crypto';
import { cpSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { join, relative, sep } from 'node:path';
const here = import.meta.dirname, web = process.argv[2], out = join(here, 'site');
const drop = /(\.symbols|flutter_service_worker\.js|flutter\.js|canvaskit\/(skwasm_heavy|wimp).*|canvaskit\/chromium\/.*|canvaskit\/chromium)$/;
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
  ['<script src="flutter_bootstrap.js" async></script>', '<script src="boot.js"></script>'],
  ['<div id="gm-text"></div>', '<div id="gm-text"></div>\n    <a id="gm-credit" href="license.html" style="position:fixed;bottom:calc(18px + env(safe-area-inset-bottom));color:#6F6964;font-size:12px;font-weight:600;text-decoration:none">Based on GymMane by InlitX</a>'],
  ['Your workouts, routines, progress and nutrition on your own server.', 'Your workouts, routines, progress and nutrition on your phone.'],
]);
{
  const p = join(out, 'index.html'), s = readFileSync(p, 'utf8');
  const cut = s.replace(/  <script>\s*\(function \(\) \{\s*var es[\s\S]*?<\/script>\n/, () => `  <script>
    window.addEventListener('flutter-first-frame', function () {
      var l = document.getElementById('gm-loader');
      if (!l) return;
      l.classList.add('gone');
      setTimeout(function () { l.remove(); }, 500);
    });
  </script>\n`);
  if (cut === s) throw new Error('index.html: loader script not found');
  writeFileSync(p, cut);
}
edit('manifest.json', [['on your own server.', 'on your phone.']]);
const text = JSON.parse(readFileSync(join(here, 'src/text.json'), 'utf8'));
edit('main.dart.js', text);
// In the WASM file every string has a fixed length, so shorter wording is padded with spaces.
let wasm = readFileSync(join(out, 'main.dart.wasm'));
for (const [a, b] of text) {
  const from = Buffer.from(a), to = Buffer.alloc(from.length, ' '), at = wasm.indexOf(from);
  if (at < 0 || wasm.indexOf(from, at + 1) >= 0 || Buffer.byteLength(b) > from.length) throw new Error(`wasm: ${a}`);
  to.write(b);
  to.copy(wasm, at);
}
writeFileSync(join(out, 'main.dart.wasm'), wasm);
for (const f of ['boot.js', 'license.html']) cpSync(join(here, 'src', f), join(out, f));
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
