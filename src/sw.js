// Runs on the phone in place of the GymMane server: answers api/*, keeps data and
// photos in IndexedDB, and keeps every app file so it opens with no internet.
const FILES = __FILES__;
const CACHE = 'gymmane-files';
const BASE = new URL('./', self.location).href;
// Chrome draws with WASM off the main thread; Safari needs the JavaScript build.
const WASM = new URL(self.location).searchParams.get('e') === 'wasm';
const OTHER = WASM ? /^(main\.dart\.js|canvaskit\/canvaskit\..*)$/ : /^(main\.dart\.(wasm|mjs)|canvaskit\/skwasm.*)$/;
const MINE = Object.keys(FILES).filter((p) => !OTHER.test(p));
const keyOf = (p) => `${BASE}${p}?h=${FILES[p]}`;

let dbp;
function db() {
  dbp ??= new Promise((ok, no) => {
    const r = indexedDB.open('gymmane', 1);
    r.onupgradeneeded = () => { r.result.createObjectStore('kv'); r.result.createObjectStore('media'); };
    r.onsuccess = () => {
      r.result.onversionchange = () => { r.result.close(); dbp = undefined; };
      r.result.onclose = () => { dbp = undefined; };
      ok(r.result);
    };
    r.onerror = () => { dbp = undefined; no(r.error); };
  });
  return dbp;
}
async function tx(store, mode, run) {
  const d = await db();
  return new Promise((ok, no) => {
    const t = d.transaction(store, mode);
    let out;
    run(t.objectStore(store), (v) => { out = v; });
    t.oncomplete = () => ok(out);
    t.onabort = t.onerror = () => no(t.error);
  });
}
const get = (store, key) => tx(store, 'readonly', (s, set) => { s.get(key).onsuccess = (e) => set(e.target.result); });

const HEAD = { 'cache-control': 'no-store', 'cross-origin-resource-policy': 'same-origin' };
const json = (body, status = 200, more = {}) =>
  new Response(JSON.stringify(body), { status, headers: { ...HEAD, 'content-type': 'application/json', ...more } });

const KEEP_DAYS = 14;
function writeState(text, baseRev) {
  return tx('kv', 'readwrite', (s, set) => {
    s.get('state').onsuccess = (e) => {
      const now = e.target.result ?? { rev: 0, text: null };
      if (baseRev !== null && now.rev !== 0 && baseRev !== now.rev) return set({ conflict: true, rev: now.rev });
      if (now.text) {
        const day = `history-${new Date().toISOString().slice(0, 10)}`;
        s.getKey(day).onsuccess = (h) => { if (h.target.result === undefined) s.put(now.text, day); };
        s.getAllKeys(IDBKeyRange.bound('history-', 'history-~')).onsuccess = (k) => {
          for (const old of k.target.result.slice(0, -KEEP_DAYS)) s.delete(old);
        };
      }
      const rev = now.rev + 1;
      s.put({ rev, text, savedAt: new Date().toISOString() }, 'state');
      set({ rev });
    };
  });
}

// Once per phone: start without falling snow, blur and sliding screens, which phones struggle to draw in a browser.
// All stay in the app's settings, and a choice made there is never touched again.
function light() {
  return tx('kv', 'readwrite', (s) => {
    s.get('light').onsuccess = (d) => {
      const done = d.target.result === true ? 1 : d.target.result ?? 0;
      if (done >= 2) return;
      s.get('state').onsuccess = (e) => {
        const now = e.target.result ?? { rev: 0, text: '{}' };
        const v = { ...JSON.parse(now.text), ...(done < 1 && { blur: false, festiveOff: true }), calm: true };
        s.put({ rev: now.rev + 1, text: JSON.stringify(v), savedAt: new Date().toISOString() }, 'state');
        s.put(2, 'light');
      };
    };
  });
}

// The app fills an empty profile with its author's name. Use a neutral one until the person types theirs.
function named() {
  return tx('kv', 'readwrite', (s) => {
    s.get('state').onsuccess = (e) => {
      const now = e.target.result ?? { rev: 0, text: '{}' };
      const v = JSON.parse(now.text), p = v.profile ?? {};
      if ((p.name && p.name !== 'InlitX') || p.handle) return;
      v.profile = { ...p, name: 'Rookie' };
      s.put({ rev: now.rev + 1, text: JSON.stringify(v), savedAt: new Date().toISOString() }, 'state');
    };
  });
}

const TYPES = { jpg: 'image/jpeg', jpeg: 'image/jpeg', png: 'image/png', webp: 'image/webp', gif: 'image/gif',
  heic: 'image/heic', mp4: 'video/mp4', webm: 'video/webm', mov: 'video/quicktime', mp3: 'audio/mpeg',
  m4a: 'audio/mp4', ogg: 'audio/ogg', wav: 'audio/wav' };
const okName = (n) => /^[A-Za-z0-9][A-Za-z0-9._-]{0,159}$/.test(n) && !n.includes('..');

function mediaReply(name, buf, range) {
  const size = buf.byteLength;
  const headers = { ...HEAD, 'cache-control': 'private, max-age=31536000, immutable', 'accept-ranges': 'bytes',
    'content-type': TYPES[name.split('.').pop().toLowerCase()] ?? 'application/octet-stream' };
  const m = /^bytes=(\d*)-(\d*)$/.exec((range ?? '').trim());
  if (!m || (!m[1] && !m[2]) || (m[1] && m[2] && +m[2] < +m[1])) return new Response(buf, { headers });
  const from = m[1] ? +m[1] : Math.max(0, size - +m[2]);
  const to = m[1] && m[2] ? Math.min(+m[2], size - 1) : size - 1;
  if (from >= size) return new Response(null, { status: 416, headers: { ...headers, 'content-range': `bytes */${size}` } });
  return new Response(buf.slice(from, to + 1),
    { status: 206, headers: { ...headers, 'content-range': `bytes ${from}-${to}/${size}` } });
}

const muted = new Set();
async function api(req, route, client) {
  try {
    const m = req.method;
    if (route === 'health') return json({ ok: true });
    if (route === 'rev' && m === 'GET') return json({ rev: (await get('kv', 'state'))?.rev ?? 0 });
    if (route === 'info' && m === 'GET') {
      const s = await get('kv', 'state');
      return json({ app: 'gymmane', version: '2.10.0', rev: s?.rev ?? 0, savedAt: s?.savedAt, source: 'web',
        auth: false, sync: { enabled: false } });
    }
    if (route === 'state' && m === 'GET') {
      const s = await get('kv', 'state');
      const more = { 'x-gymmane-rev': `${s?.rev ?? 0}`, 'x-gymmane-source': s ? 'web' : 'none' };
      if (!s) return new Response(null, { status: 204, headers: { ...HEAD, ...more } });
      return new Response(s.text, { headers: { ...HEAD, 'content-type': 'application/json', ...more } });
    }
    if (route === 'state' && m === 'PUT') {
      if (muted.has(client)) return json({ rev: (await get('kv', 'state'))?.rev ?? 0 });
      const text = await req.text();
      try {
        const v = JSON.parse(text);
        if (!v || typeof v !== 'object' || Array.isArray(v)) throw 0;
      } catch { return json({ error: 'invalid' }, 400); }
      const base = parseInt(req.headers.get('x-gymmane-base-rev') ?? '', 10);
      const r = await writeState(text, Number.isNaN(base) ? null : base);
      return json({ rev: r.rev }, r.conflict ? 409 : 200);
    }
    if (route.startsWith('media/')) {
      const name = decodeURIComponent(route.slice(6));
      if (!okName(name)) return json({ error: 'name' }, 400);
      if (m === 'GET' || m === 'HEAD') {
        const buf = await get('media', name);
        return buf ? mediaReply(name, buf, req.headers.get('range')) : json({ error: 'missing' }, 404);
      }
      if (m === 'PUT') {
        const buf = await req.arrayBuffer();
        await tx('media', 'readwrite', (s) => s.put(buf, name));
        return json({ ok: true });
      }
      if (m === 'DELETE') {
        await tx('media', 'readwrite', (s) => s.delete(name));
        return json({ ok: true });
      }
    }
    if (route.startsWith('sync/')) return json({ enabled: false });
    return json({ error: 'not found' }, 404);
  } catch (e) {
    return json({ error: `${e?.name ?? e}` }, 507);
  }
}

// These two headers let Chrome draw in a separate thread. GitHub Pages can't send them.
function dressed(res) {
  if (!res.ok) return res;
  const h = new Headers(res.headers);
  h.set('cross-origin-opener-policy', 'same-origin');
  h.set('cross-origin-embedder-policy', 'require-corp');
  h.set('cross-origin-resource-policy', 'same-origin');
  return new Response(res.body, { status: res.status, headers: h });
}

async function file(path) {
  const cache = await caches.open(CACHE);
  const hit = await cache.match(keyOf(path));
  if (hit) return hit;
  let res;
  try {
    res = await fetch(`${BASE}${path}`, { cache: 'no-cache' });
  } catch (e) {
    // No internet right after an update: the previous copy is better than nothing.
    const before = await cache.match(`${BASE}${path}`, { ignoreSearch: true });
    if (before) return before;
    throw e;
  }
  if (res.ok && res.status === 200) {
    try { await cache.put(keyOf(path), res.clone()); } catch {}
  }
  return res;
}

// Only one of these runs at a time; the page asks again if the phone cut it short.
let filling, stop = false;
function fill() {
  filling ??= (async () => {
    const cache = await caches.open(CACHE);
    const have = new Set((await cache.keys()).map((r) => r.url));
    const todo = MINE.filter((p) => !have.has(new URL(keyOf(p)).href));
    let failed = 0;
    await Promise.all(Array.from({ length: 3 }, async () => {
      // A new version can't take over while this one is still downloading, so make way for it.
      for (let p; !stop && !self.registration.waiting && (p = todo.shift());) {
        try { if (!(await file(p)).ok) failed++; } catch { failed++; }
      }
    }));
    if (failed || todo.length) return false;
    const wanted = new Set(MINE.map((p) => new URL(keyOf(p)).href));
    for (const r of await cache.keys()) if (!wanted.has(r.url)) await cache.delete(r);
    return true;
  })().finally(() => { filling = undefined; });
  return filling;
}

// The first published version registers this file without "?e=" and can't switch by itself.
const OLD_PAGE = !new URL(self.location).searchParams.has('e');
const CORE = MINE.filter((p) => !p.startsWith('assets/'));

self.addEventListener('install', (e) => {
  // First install: start at once. Update: get the program itself first. Pictures follow later,
  // because an iPhone cuts long downloads short and the update would never finish.
  if (OLD_PAGE) self.skipWaiting();
  if (!self.registration.active || OLD_PAGE) return;
  e.waitUntil(Promise.all(CORE.map((p) => file(p).then((r) => { if (!r.ok) throw new Error(p); }))));
});
self.addEventListener('activate', (e) => e.waitUntil((async () => {
  await self.clients.claim();
  if (!OLD_PAGE) return;
  for (const c of await self.clients.matchAll({ type: 'window' })) c.navigate(c.url).catch(() => {});
})()));
self.addEventListener('message', (e) => {
  if (e.data?.take) {
    // Data pasted from another icon. The page that is still open must not write over it.
    muted.add(e.source.id);
    return e.waitUntil(writeState(e.data.take, null).then(() => e.ports[0]?.postMessage(true)));
  }
  if (e.data === 'skip') return self.skipWaiting();
  if (e.data === 'stop') { stop = true; return; }
  if (e.data === 'light' || e.data === 'name') return e.waitUntil((e.data === 'light' ? light().then(named) : named()).finally(() => e.ports[0]?.postMessage(true)));
  if (e.data !== 'fill') return;
  e.waitUntil(fill().then((ok) => e.ports[0]?.postMessage(ok)));
});
self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url);
  if (!url.href.startsWith(BASE)) return;
  let path;
  try { path = decodeURIComponent(url.pathname.slice(new URL(BASE).pathname.length)); } catch { return; }
  if (path.startsWith('api/')) return e.respondWith(api(e.request, url.pathname.slice(new URL(BASE).pathname.length + 4), e.clientId));
  if (e.request.method !== 'GET') return;
  if (path === '') path = 'index.html';
  if (path in FILES) return e.respondWith(file(path).then(dressed));
});
