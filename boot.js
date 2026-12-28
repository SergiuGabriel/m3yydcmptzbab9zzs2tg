(function () {
  var ua = navigator.userAgent;
  var iphone = /iPhone|iPad|iPod/.test(ua) || (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1);
  var mobile = iphone || /Android/.test(ua);
  var chrome = +((/Chrome\/(\d+)/.exec(ua) || [])[1] || 0);
  var wasm = !iphone && chrome >= 119 && 'ImageDecoder' in window && !!(window.Intl && Intl.v8BreakIterator);
  var safari = !chrome && /AppleWebKit/.test(ua);
  var installed = navigator.standalone === true || matchMedia('(display-mode: standalone)').matches;
  var zone = '';
  try { zone = Intl.DateTimeFormat().resolvedOptions().timeZone; } catch (e) {}
  var ro = /^ro/i.test(navigator.language || '') || zone === 'Europe/Bucharest' || zone === 'Europe/Chisinau';
  var T = ro ? {
    install: 'Instalează', title: 'Pune aplicația pe telefon', later: 'Continuă în browser',
    why: 'Se deschide ca orice aplicație, merge și fără internet și se actualizează singură.',
    ios: ['Deschide linkul în <b>Safari</b>.', 'Apasă <b>Partajare</b> {share}. Dacă nu o vezi, apasă întâi <b>•••</b>.', 'Alege <b>Adaugă pe ecranul principal</b>, apoi <b>Adaugă</b>.', 'Deschide aplicația de pe iconiță.'],
    droid: ['Deschide linkul în <b>Chrome</b>.', 'Apasă meniul <b>⋮</b> din colț.', 'Alege <b>Instalează aplicația</b> sau <b>Adaugă pe ecranul de pornire</b>.'],
    done: 'Instalată. Deschide-o de pe iconiță.', fresh: 'Versiune nouă', update: 'Actualizează', again: 'Încearcă din nou',
    wait: 'Se încarcă…', slow: 'Prima dată durează puțin mai mult.', fail: 'Nu a pornit. Verifică internetul și încearcă din nou.',
    safe: 'Nu a pornit. Datele tale sunt în siguranță.', privat: 'Deschide linkul în Safari sau Chrome, nu într-o filă privată.'
  } : {
    install: 'Install', title: 'Put the app on your phone', later: 'Continue in the browser',
    why: 'It opens like any app, works offline and updates itself.',
    ios: ['Open the link in <b>Safari</b>.', 'Tap <b>Share</b> {share}. If you don\'t see it, tap <b>•••</b> first.', 'Choose <b>Add to Home Screen</b>, then <b>Add</b>.', 'Open the app from its icon.'],
    droid: ['Open the link in <b>Chrome</b>.', 'Tap the <b>⋮</b> menu in the corner.', 'Choose <b>Install app</b> or <b>Add to Home screen</b>.'],
    done: 'Installed. Open it from its icon.', fresh: 'New version', update: 'Update', again: 'Try again',
    wait: 'Loading…', slow: 'The first time takes a little longer.', fail: 'It didn\'t start. Check your connection and try again.',
    safe: 'It didn\'t start. Your data is safe.', privat: 'Open the link in Safari or Chrome, not in a private tab.'
  };
  var text = document.getElementById('gm-text');
  var sw = navigator.serviceWorker;
  var reg, started = false, leaving = false;
  function keep(store, k, v) {
    try { return v === undefined ? store().getItem(k) : store().setItem(k, v); } catch (e) { return null; }
  }
  var local = function () { return localStorage; }, session = function () { return sessionStorage; };
  var had = keep(local, 'gm-phone-ready') === '1';

  var css = document.createElement('style');
  css.textContent = '.gm-btn{padding:15px 24px;border:0;border-radius:16px;background:#D9A184;color:#0A0A0A;font:800 16px GymManeLoader,-apple-system,sans-serif}' +
    '#gm-install{position:fixed;inset:0;z-index:20;background:#0A0A0A;color:#F2EEE9;overflow:auto;font:600 16px/1.45 GymManeLoader,-apple-system,sans-serif;display:flex;flex-direction:column;box-sizing:border-box;padding:calc(48px + env(safe-area-inset-top)) 26px calc(26px + env(safe-area-inset-bottom))}' +
    '#gm-install img{width:76px;height:76px;border-radius:19px}#gm-install h1{font-size:29px;line-height:1.15;margin:22px 0 10px;font-weight:800}' +
    '#gm-install p{color:#A39C95;margin:0 0 24px}#gm-install ol{margin:0 0 28px;padding:0;list-style:none;counter-reset:n}' +
    '#gm-install li{counter-increment:n;display:flex;gap:14px;padding:14px 16px;margin-bottom:8px;background:#1A1918;border-radius:16px}' +
    '#gm-install li:before{content:counter(n);color:#D9A184;font-weight:800}#gm-install svg{vertical-align:-4px}' +
    '#gm-later{margin-top:auto;padding:16px;background:none;border:0;color:#A39C95;font:600 15px GymManeLoader,-apple-system,sans-serif}' +
    '#gm-new{position:fixed;z-index:30;left:16px;right:16px;top:calc(12px + env(safe-area-inset-top));max-width:420px;margin:auto;display:flex;align-items:center;justify-content:space-between;padding:10px 10px 10px 18px;background:#262422;color:#F2EEE9;border-radius:18px;font:700 15px GymManeLoader,-apple-system,sans-serif;box-shadow:0 10px 34px #000a}#gm-new .gm-btn{padding:11px 16px;font-size:14px;border-radius:12px}';
  document.head.appendChild(css);

  function stop(msg) {
    text.textContent = msg;
    var b = document.createElement('button');
    b.className = 'gm-btn';
    b.style.marginTop = '16px';
    b.textContent = T.again;
    b.onclick = function () { location.reload(); };
    text.after(b);
  }
  function tell(msg, done) {
    var c = sw && sw.controller;
    if (!c) return done(false);
    var ch = new MessageChannel(), t = setTimeout(function () { end(false); }, msg === 'fill' ? 60000 : 4000), over = false;
    function end(v) { if (over) return; over = true; clearTimeout(t); done(v); }
    ch.port1.onmessage = function (e) { end(e.data); };
    c.postMessage(msg, [ch.port2]);
  }
  function fill() { tell('fill', function (ok) { if (!ok) setTimeout(fill, 30000); }); }

  // Updates: a new version downloads in the background. It takes over when the app is next
  // opened or comes back after a break, never in the middle of a workout.
  function apply() {
    if (leaving || !reg || !reg.waiting) return;
    leaving = true;
    sw.addEventListener('controllerchange', function () { location.reload(); });
    reg.waiting.postMessage('skip');
  }
  function training(done) {
    fetch('api/state').then(function (r) { return r.status === 200 ? r.json() : {}; })
      .then(function (s) { done(!!s.live); }, function () { done(true); });
  }
  function offer() {
    if (!started || !reg.waiting || document.getElementById('gm-new')) return;
    training(function (busy) {
      if (busy || document.getElementById('gm-new')) return;
      var d = document.createElement('div'), b = document.createElement('button');
      d.id = 'gm-new';
      d.textContent = T.fresh;
      b.className = 'gm-btn';
      b.textContent = T.update;
      b.onclick = apply;
      d.appendChild(b);
      document.body.appendChild(d);
    });
  }
  function watch() {
    var away = 0;
    function look() { reg.update().catch(function () {}); }
    function follow(w) {
      if (w) w.addEventListener('statechange', function () { if (w.state === 'installed' && sw.controller) offer(); });
    }
    follow(reg.installing);
    reg.addEventListener('updatefound', function () { follow(reg.installing); });
    document.addEventListener('visibilitychange', function () {
      if (document.visibilityState === 'hidden') { away = Date.now(); return; }
      if (reg.waiting && away && Date.now() - away > 20000) training(function (busy) { if (!busy) apply(); });
      else look();
    });
    setInterval(look, 30 * 60 * 1000);
  }

  function app() {
    window.gmConfig = wasm ? { renderer: 'skwasm' } : { renderer: 'canvaskit', canvasKitVariant: 'full' };
    if (safari && mobile && window.devicePixelRatio > 2) {
      try { Object.defineProperty(window, 'devicePixelRatio', { configurable: true, get: function () { return 2; } }); } catch (e) {}
    }
    window.addEventListener('flutter-first-frame', function () { setTimeout(fill, 8000); });
    var s = document.createElement('script');
    s.src = 'flutter_bootstrap.js';
    document.body.appendChild(s);
  }
  function go() {
    if (started || leaving) return;
    // The first page came straight from the site; one quick reload gives Chrome its drawing thread.
    if (wasm && !window.crossOriginIsolated && !keep(session, 'gm-iso')) {
      keep(session, 'gm-iso', '1');
      leaving = true;
      return location.reload();
    }
    started = true;
    keep(local, 'gm-phone-ready', '1');
    if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(function () {});
    if (safari && mobile) tell('light', app); else app();
  }
  function start(run) {
    if (!sw) return stop(T.privat);
    if (run) {
      sw.addEventListener('controllerchange', go);
      setTimeout(function () { if (!started && !leaving) stop(had ? T.safe : T.fail); }, 25000);
    }
    var was = !!sw.controller;
    sw.register('sw.js?e=' + (wasm ? 'wasm' : 'js'), { updateViaCache: 'none' }).then(function (r) {
      reg = r;
      watch();
      if (!run) return;
      if (was && r.waiting) return apply();
      if (sw.controller) go();
    }, function () {
      if (!run) return;
      if (sw.controller) go(); else stop(T.fail);
    });
  }

  function installPage() {
    var share = '<svg width="20" height="22" viewBox="0 0 20 22" fill="none" stroke="#D9A184" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M10 14V2M6 5.5 10 1.8l4 3.7M6 9H3.5v11h13V9H14"/></svg>';
    var d = document.createElement('div'), ask;
    d.id = 'gm-install';
    d.innerHTML = '<img src="icons/Icon-192.png" alt=""><h1>' + T.title + '</h1><p>' + T.why + '</p><ol>' +
      (iphone ? T.ios : T.droid).map(function (x) { return '<li><span>' + x.replace('{share}', share) + '</span></li>'; }).join('') +
      '</ol><button class="gm-btn" id="gm-go" hidden>' + T.install + '</button><button id="gm-later">' + T.later + '</button>';
    document.body.appendChild(d);
    var b = d.querySelector('#gm-go'), steps = d.querySelector('ol');
    addEventListener('beforeinstallprompt', function (e) {
      e.preventDefault();
      ask = e;
      b.hidden = false;
      steps.hidden = true;
      steps.style.display = 'none';
    });
    b.onclick = function () { if (ask) { ask.prompt(); ask = null; b.hidden = true; steps.style.display = ''; } };
    addEventListener('appinstalled', function () {
      b.hidden = true;
      steps.style.display = 'none';
      d.querySelector('p').textContent = T.done;
    });
    d.querySelector('#gm-later').onclick = function () { keep(session, 'gm-web', '1'); location.reload(); };
  }

  text.textContent = T.wait;
  setTimeout(function () { if (!started) return; if (document.getElementById('gm-loader')) text.textContent = T.slow; }, 6000);
  if (mobile && !installed && !keep(session, 'gm-web')) {
    installPage();
    if (!iphone) start(false);
  } else start(true);
})();
