// Needs Playwright. Usage: node test/run.mjs [folder of an older site, to test updating from it]
import http from 'node:http'; import { createHash } from 'node:crypto'; import { readFileSync, existsSync } from 'node:fs'; import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); let pw;
for (const p of ['playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright', '/opt/npm-tools/node_modules/playwright', '/opt/node22/lib/node_modules/playwright']) { try { pw = req(p); break; } catch {} }
const now = new URL('../site/', import.meta.url).pathname; let site = process.argv[2] ? process.argv[2] + '/' : now, bump = '', up = true;
const T = { html: 'text/html', js: 'text/javascript', mjs: 'text/javascript', json: 'application/json', wasm: 'application/wasm', png: 'image/png', webp: 'image/webp', ttf: 'font/ttf' };
const srv = http.createServer((q, r) => {
  if (!up) return q.socket.destroy();
  let p = decodeURIComponent(new URL(q.url, 'http://x').pathname); if (!p.startsWith('/app/')) { r.writeHead(404); return r.end(); }
  p = p.slice(5) || 'index.html'; if (!existsSync(site + p)) { r.writeHead(404); return r.end(); }
  let b = readFileSync(site + p);
  if (bump && p === 'version.json') b = Buffer.from(bump);
  if (bump && p === 'sw.js') b = Buffer.from(b.toString().replace(/"version\.json":"[0-9a-f]+"/, `"version.json":"${createHash('sha256').update(bump).digest('hex').slice(0, 10)}"`));
  r.writeHead(200, { 'content-type': T[p.split('.').pop()] ?? 'application/octet-stream' }); r.end(b);
}).listen(8123);
const URL_ = 'http://localhost:8123/app/', say = (n, ok, x = '') => console.log(ok ? 'ok  ' : 'FAIL', n, x);
const ANDROID = 'Mozilla/5.0 (Linux; Android 15; Pixel 9) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Mobile Safari/537.36';
const IPHONE = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Mobile/15E148 Safari/604.1';
const open = async (ua, opts = {}) => pw.chromium.launchPersistentContext(`/tmp/gm${Date.now()}`, { userAgent: ua, viewport: { width: 393, height: 852 }, deviceScaleFactor: 3, hasTouch: true, isMobile: true, locale: 'ro-RO', args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'], ...opts });
const ready = async (p) => { await p.waitForFunction(() => window.gmConfig && !document.getElementById('gm-loader'), null, { timeout: 60000 }); await p.waitForTimeout(1500); };
const state = (p) => p.evaluate(async () => { const r = await fetch('api/state'); return r.status === 200 ? r.json() : null; });
const cached = (p) => p.evaluate(async () => (await (await caches.open('gymmane-files')).keys()).map((r) => r.url));
const tap = async (p, x, y, w = 1300) => { await p.touchscreen.tap(x, y); await p.waitForTimeout(w); };

for (const [name, ua] of [['android', ANDROID], ['iphone', IPHONE]]) {
  if (process.argv[2]) break;
  up = true; bump = ''; console.log('--', name);
  const ctx = await open(ua); let page = await ctx.newPage(); page.on('pageerror', (e) => console.log('     page error', String(e).slice(0, 160)));
  await page.goto(URL_); await page.waitForSelector('#gm-install'); await page.waitForTimeout(500); await page.screenshot({ path: `/tmp/t-${name}-install.png` }); say('install page', true);
  await page.tap('#gm-later'); await page.waitForTimeout(500); await ready(page); await page.tap('#gm-bar-top button'); await page.waitForSelector('#gm-install'); await page.tap('#gm-later'); say('install button in the app', !(await page.$('#gm-install')));
  const cfg = await page.evaluate(() => [gmConfig.renderer, crossOriginIsolated, devicePixelRatio]);
  say('engine', name === 'android' ? cfg[0] === 'skwasm' && cfg[1] && cfg[2] === 2 : cfg[0] === 'canvaskit' && cfg[2] === 2, JSON.stringify(cfg)); await page.screenshot({ path: `/tmp/t-${name}-1.png` });
  let s = await state(page); say('light effects', s?.blur === false && s.festiveOff === true && s.calm === true && s.profile.name === 'Rookie', JSON.stringify(s)?.slice(0, 90));
  await tap(page, 196, 804); await tap(page, 196, 625); await page.keyboard.type('Ana'); await page.waitForTimeout(500); await tap(page, 240, 804);
  await tap(page, 360, 88, 5000); await tap(page, 196, 762, 3000); await page.screenshot({ path: `/tmp/t-${name}-home.png` }); s = await state(page); say('set up and saved', s?.onboarded === true && s.profile.name === 'Ana', `blur ${s.blur} festiveOff ${s.festiveOff}`);
  let n; for (let i = 0; i < 40; i++) { await page.waitForTimeout(1000); const c = await cached(page); if (c.length === n && i > 14) break; n = c.length; }
  const c = await cached(page); say('offline files', !c.some((u) => (name === 'android' ? /main\.dart\.js|canvaskit\.wasm/ : /main\.dart\.wasm|skwasm/).test(u)) && c.length > 1530, `${c.length} files, ${await page.evaluate(async () => ((await navigator.storage.estimate()).usage / 1e6).toFixed(0))} MB`);
  // new version, while the app is open
  bump = '{"v":2}'; await page.evaluate(async () => (await navigator.serviceWorker.getRegistration()).update()); await page.waitForSelector('#gm-new', { timeout: 20000 }); await page.screenshot({ path: `/tmp/t-${name}-new.png` });
  await page.evaluate(() => { window.__old = 1; }); await page.tap('#gm-new button'); await page.waitForFunction(() => !window.__old); await ready(page);
  say('update by button', (await page.evaluate(async () => (await fetch('version.json')).text())) === '{"v":2}' && (await state(page)).onboarded);
  // new version found, then closed and opened again with no internet
  bump = '{"v":3}'; await page.evaluate(async () => { const r = await navigator.serviceWorker.getRegistration(); await r.update(); while (!r.waiting) await new Promise((k) => setTimeout(k, 100)); });
  up = false; await page.evaluate(() => { window.__old = 1; }); await page.reload().catch(() => {}); await page.waitForTimeout(1500); await ready(page);
  say('update on reopening, offline', (await page.evaluate(async () => (await fetch('version.json')).text())) === '{"v":3}' && (await state(page)).onboarded);
  up = true; await page.goto(URL_ + '?test'); await ready(page); await page.waitForTimeout(2500); await page.screenshot({ path: `/tmp/t-${name}-test.png` });
  await ctx.close();
}
if (process.argv[2]) for (const reset of [false, true]) {
  // An iPhone left on the first version: it must move when the browser looks for an update, or through nou.html, and keep its data.
  site = process.argv[2] + '/'; console.log('-- from the first version', reset ? 'through nou.html' : 'by update'); const ctx = await open(IPHONE); let page = await ctx.newPage(); await page.goto(URL_); await page.waitForFunction(() => !document.getElementById('gm-loader'), null, { timeout: 60000 }); await page.waitForTimeout(2500);
  await tap(page, 360, 35, 5000); say('set up on old', (await state(page))?.onboarded); site = now;
  if (reset) await page.goto(URL_ + 'nou.html'); else { await page.close(); page = await ctx.newPage(); await page.goto(URL_); await page.waitForTimeout(3000); await page.evaluate(async () => { (await navigator.serviceWorker.getRegistration())?.update(); }).catch(() => {}); }
  await page.waitForSelector('#gm-install', { timeout: 30000 }); await page.tap('#gm-later'); await page.waitForTimeout(500); await ready(page);
  const s = await state(page); say('new version, data kept', s?.onboarded && s.blur === false && s.calm === true && (await page.title()) === 'GymRookie'); await ctx.close();
}
// The app has to fill the screen of every phone, whatever edges it leaves out.
if (!process.argv[2]) { site = now; bump = ''; up = true; console.log('-- screens');
  // screen, height of the page, what the phone reports at the top and bottom, what must stay free
  for (const [name, ua, w, sh, h, t, b, top, bottom] of [
    ['iPhone Pro Max, old icon', IPHONE, 440, 956, 894, 62, 34, 62, 0], ['iPhone Pro Max', IPHONE, 440, 956, 894, 0, 34, 0, 17], ['iPhone 17', IPHONE, 402, 874, 812, 0, 34, 0, 17],
    ['iPhone mini', IPHONE, 375, 812, 762, 0, 34, 0, 17], ['iPhone SE', IPHONE, 375, 667, 647, 0, 0, 0, 0], ['iPhone 5', IPHONE, 320, 568, 548, 0, 0, 0, 0],
    ['small Android', ANDROID, 360, 640, 616, 0, 0, 0, 0], ['Android, whole screen', ANDROID, 412, 915, 915, 28, 48, 28, 48], ['folded Android', ANDROID, 344, 882, 882, 24, 24, 24, 24]]) {
    const ctx = await open(ua, { viewport: { width: w, height: h }, screen: { width: w, height: sh } });
    await ctx.addInitScript(() => { const m = matchMedia; window.matchMedia = (q) => /standalone/.test(q) ? { matches: true, addEventListener() {}, addListener() {} } : m.call(window, q); Object.defineProperty(Navigator.prototype, 'standalone', { get: () => true }); });
    const page = await ctx.newPage(), cdp = await ctx.newCDPSession(page); await cdp.send('Emulation.setSafeAreaInsetsOverride', { insets: { top: t, bottom: b, left: 0, right: 0 } });
    await page.goto(URL_); await ready(page);
    const r = await page.evaluate(() => { const x = document.getElementById('gm-host').getBoundingClientRect(); return [x.top, innerHeight - x.bottom, x.left, innerWidth - x.right]; });
    say(name, r.join() === [top, bottom, 0, 0].join(), r.join()); await ctx.close();
  }
}
srv.close();
