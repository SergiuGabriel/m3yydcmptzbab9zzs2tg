// node build.mjs <web folder of gymmane-selfhost 2.10.0>  ->  site/
import { createHash } from 'node:crypto';
import { cpSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { join, relative, sep } from 'node:path';
const here = import.meta.dirname, web = process.argv[2], out = join(here, 'site');
const drop = /(\.symbols|main\.dart\.(wasm|mjs)|flutter_service_worker\.js|flutter\.js|canvaskit\/(skwasm|wimp).*|canvaskit\/chromium\/.*|canvaskit\/chromium)$/;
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
  ['{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},', ''],
  ['_flutter.loader.load();', '_flutter.loader.load({ config: { canvasKitVariant: "full" } });'],
]);
edit('index.html', [
  ['<base href="/">', '<base href="./">'],
  ['<script src="flutter_bootstrap.js" async></script>', '<script src="boot.js"></script>'],
  ['<div id="gm-text"></div>', '<div id="gm-text"></div>\n    <a id="gm-credit" href="license.html" style="position:fixed;bottom:calc(18px + env(safe-area-inset-bottom));color:#6F6964;font-size:12px;font-weight:600;text-decoration:none">Based on GymMane by InlitX</a>'],
  ['Your workouts, routines, progress and nutrition on your own server.', 'Your workouts, routines, progress and nutrition on your phone.'],
]);
edit('manifest.json', [['on your own server.', 'on your phone.']]);
edit('main.dart.js', JSON.parse(readFileSync(join(here, 'src/text.json'), 'utf8')));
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
