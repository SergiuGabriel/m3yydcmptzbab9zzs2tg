(function () {
  var ua = navigator.userAgent;
  var iphone = /iPhone|iPad|iPod/.test(ua) || (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1);
  var mobile = iphone || /Android/.test(ua);
  var chrome = +((/Chrome\/(\d+)/.exec(ua) || [])[1] || 0);
  var wasm = !iphone && chrome >= 119 && 'ImageDecoder' in window && !!(window.Intl && Intl.v8BreakIterator);
  // A second drawing engine to try on iPhone, from the ?test page. If it fails to start once, it is dropped.
  var trial = false;
  try {
    if (localStorage.getItem('gm-engine') === '2') {
      if (localStorage.getItem('gm-trying')) { localStorage.removeItem('gm-engine'); localStorage.removeItem('gm-trying'); }
      else { trial = true; localStorage.setItem('gm-trying', '1'); }
    }
  } catch (e) {}
  if (trial) wasm = true;
  var safari = !chrome && /AppleWebKit/.test(ua);
  var installed = navigator.standalone === true || matchMedia('(display-mode: standalone)').matches;
  var test = /[?&]test\b/.test(location.search);
  try { if (localStorage.getItem('gm-test') === '1') test = true; } catch (e) {}
  var zone = '';
  try { zone = Intl.DateTimeFormat().resolvedOptions().timeZone; } catch (e) {}
  var ro = /^ro/i.test(navigator.language || '') || zone === 'Europe/Bucharest' || zone === 'Europe/Chisinau';
  var T = ro ? {
    install: '⬇ Instalează aplicația', title: 'Instalează aplicația pe telefon', qr: 'Deschide camera telefonului și scanează codul, apoi apasă pe link.', close: 'Înapoi la aplicație', later: 'Continuă în browser',
    why: 'Se deschide ca orice aplicație, merge și fără internet și se actualizează singură.',
    ios: ['Deschide linkul în <b>Safari</b>.', 'Apasă <b>Partajare</b> {share}. Dacă nu o vezi, apasă întâi <b>•••</b>.', 'Alege <b>Adaugă pe ecranul principal</b>, apoi <b>Adaugă</b>.', 'Deschide aplicația de pe iconiță.'],
    droid: ['Deschide linkul în <b>Chrome</b>.', 'Apasă meniul <b>⋮</b> din colț.', 'Alege <b>Instalează aplicația</b> sau <b>Adaugă pe ecranul de pornire</b>.'],
    done: 'Instalată. Deschide-o de pe iconiță.', fresh: 'Versiune nouă', update: 'Actualizează', again: 'Încearcă din nou',
    wait: 'Se încarcă…', slow: 'Prima dată durează puțin mai mult.', fail: 'Nu a pornit. Verifică internetul și încearcă din nou.',
    safe: 'Nu a pornit. Datele tale sunt în siguranță.', privat: 'Deschide linkul în Safari sau Chrome, nu într-o filă privată.'
  } : {
    install: '⬇ Install the app', title: 'Install the app on your phone', qr: 'Open your phone\'s camera, scan the code, then tap the link.', close: 'Back to the app', later: 'Continue in the browser',
    why: 'It opens like any app, works offline and updates itself.',
    ios: ['Open the link in <b>Safari</b>.', 'Tap <b>Share</b> {share}. If you don\'t see it, tap <b>•••</b> first.', 'Choose <b>Add to Home Screen</b>, then <b>Add</b>.', 'Open the app from its icon.'],
    droid: ['Open the link in <b>Chrome</b>.', 'Tap the <b>⋮</b> menu in the corner.', 'Choose <b>Install app</b> or <b>Add to Home screen</b>.'],
    done: 'Installed. Open it from its icon.', fresh: 'New version', update: 'Update', again: 'Try again',
    wait: 'Loading…', slow: 'The first time takes a little longer.', fail: 'It didn\'t start. Check your connection and try again.',
    safe: 'It didn\'t start. Your data is safe.', privat: 'Open the link in Safari or Chrome, not in a private tab.'
  };
  var text = document.getElementById('gm-text');
  var sw = navigator.serviceWorker;
  var ask, onAsk = function () {};
  addEventListener('beforeinstallprompt', function (e) { e.preventDefault(); ask = e; onAsk(); });
  var reg, started = false, leaving = false;
  function keep(store, k, v) {
    try { return v === undefined ? store().getItem(k) : store().setItem(k, v); } catch (e) { return null; }
  }
  var local = function () { return localStorage; }, session = function () { return sessionStorage; };
  var had = keep(local, 'gm-phone-ready') === '1';

  var css = document.createElement('style');
  css.textContent = '.gm-btn{padding:15px 24px;border:0;border-radius:16px;background:#0A84FF;color:#fff;font:800 16px GymManeLoader,-apple-system,sans-serif}' +
    '#gm-install{position:fixed;inset:0;z-index:20;background:#0A0A0A;color:#F2EEE9;overflow:auto;font:600 16px/1.45 GymManeLoader,-apple-system,sans-serif;display:flex;flex-direction:column;box-sizing:border-box;padding:calc(48px + env(safe-area-inset-top)) 26px calc(26px + env(safe-area-inset-bottom))}' +
    '#gm-install img{width:76px;height:76px;border-radius:19px}#gm-install h1{font-size:29px;line-height:1.15;margin:22px 0 10px;font-weight:800}' +
    '#gm-install p{color:#A39C95;margin:0 0 24px}#gm-install ol{margin:0 0 28px;padding:0;list-style:none;counter-reset:n}' +
    '#gm-install li{counter-increment:n;display:flex;gap:14px;padding:14px 16px;margin-bottom:8px;background:#1A1918;border-radius:16px}' +
    '#gm-install li:before{content:counter(n);color:#D9A184;font-weight:800}#gm-install svg{vertical-align:-4px}' +
    '#gm-install .gm-qr{width:200px;height:200px;border-radius:18px;margin:0 0 24px}#gm-install{align-items:center}#gm-install>*{flex-shrink:0;width:100%;max-width:440px;box-sizing:border-box}#gm-install>img{width:76px;align-self:flex-start;margin-left:max(0px,calc(50% - 220px))}#gm-install .gm-btn{padding:18px;margin-bottom:24px;font-size:18px}' +
    '#gm-bar-top{position:fixed;inset:0 0 auto;height:56px;z-index:5;display:flex;align-items:center;justify-content:center;background:#0A0A0A}#gm-bar-top .gm-btn{padding:10px 20px;border-radius:14px;font-size:15px}#gm-host{position:fixed;inset:env(safe-area-inset-top) env(safe-area-inset-right) calc(env(safe-area-inset-bottom) * .5) env(safe-area-inset-left);overflow:hidden}' +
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
    if (sw.controller) sw.controller.postMessage('stop');
    reg.waiting.postMessage('skip');
    // If the switch never comes, carry on with the version at hand.
    setTimeout(function () { leaving = false; if (started) location.reload(); else go(); }, 6000);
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
      b.onclick = function () { b.textContent = '…'; apply(); };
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
    window.gmConfig = trial ? { renderer: 'skwasm', wasmAllowList: { webkit: true, blink: true } } : wasm ? { renderer: 'skwasm' } : { renderer: 'canvaskit', canvasKitVariant: 'full' };
    // Always give the app a box of its own. Left to itself it takes over the whole page, and on an
    // iPhone's Home Screen taps then land away from what is drawn under the finger.
    var host = document.createElement('div');
    host.id = 'gm-host';
    document.body.appendChild(host);
    window.gmConfig.hostElement = host;
    if (iphone) {
      var home = function () { if (window.scrollX || window.scrollY) window.scrollTo(0, 0); };
      addEventListener('scroll', home);
      addEventListener('focusout', function () { setTimeout(home, 60); setTimeout(home, 400); });
      if (window.visualViewport) visualViewport.addEventListener('resize', function () { if (visualViewport.height > innerHeight * 0.85) home(); });
    }
    if (!installed) {
      // In a browser a bar on top always offers to install it.
      var bar = document.createElement('div'), b = document.createElement('button');
      bar.id = 'gm-bar-top';
      host.style.top = '56px';
      b.className = 'gm-btn';
      b.textContent = T.install;
      b.onclick = function () { if (ask && mobile) prompt(); else installPage(true); };
      bar.appendChild(b);
      document.body.append(bar);
      addEventListener('appinstalled', function () { b.textContent = T.done; b.disabled = true; });
    }
    if (mobile && window.devicePixelRatio > 2) {
      try { Object.defineProperty(window, 'devicePixelRatio', { configurable: true, get: function () { return 2; } }); } catch (e) {}
    }
    window.addEventListener('flutter-first-frame', function () { setTimeout(fill, 8000); setTimeout(function () { try { localStorage.removeItem('gm-trying'); } catch (e) {} }, 3000); });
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
    tell(mobile ? 'light' : 'name', app);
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

  // Opened with ?test at the end of the link: shows what this phone uses and how smoothly it draws.
  function measure() {
    var touch = '-';
    addEventListener('pointerdown', function (e) {
      touch = Math.round(e.clientX) + ',' + Math.round(e.clientY);
      var o = document.createElement('div');
      o.style.cssText = 'position:fixed;z-index:42;width:22px;height:22px;margin:-11px;border-radius:50%;border:2px solid #ff3b30;pointer-events:none;left:' + e.clientX + 'px;top:' + e.clientY + 'px';
      document.body.appendChild(o);
      setTimeout(function () { o.remove(); }, 900);
    }, true);
    var real = window.devicePixelRatio, d = document.createElement('div'), from = 0, last = 0, n = 0, slow = 0, worst = 0, low = 999, all = 0, bad = 0, gpu = '?';
    d.style.cssText = 'position:fixed;z-index:40;left:8px;bottom:110px;padding:10px 12px;border-radius:12px;background:#000d;color:#7CFC9A;font:600 12px/1.5 ui-monospace,monospace;white-space:pre-wrap;max-width:82vw;pointer-events:none';
    document.body.appendChild(d);
    var e2 = document.createElement('button');
    e2.className = 'gm-btn';
    e2.textContent = trial ? 'Motor 1' : 'Motor 2';
    e2.style.cssText = 'position:fixed;z-index:41;right:8px;bottom:110px;padding:10px 14px;font-size:14px';
    e2.onclick = function () {
      try { localStorage.removeItem('gm-trying'); if (trial) localStorage.removeItem('gm-engine'); else localStorage.setItem('gm-engine', '2'); } catch (e) {}
      location.reload();
    };
    if (iphone) document.body.appendChild(e2);
    try {
      var g = document.createElement('canvas').getContext('webgl'), x = g.getExtension('WEBGL_debug_renderer_info');
      gpu = g.getParameter(x ? x.UNMASKED_RENDERER_WEBGL : g.RENDERER);
      g.getExtension('WEBGL_lose_context').loseContext();
    } catch (e) {}
    var os = (/(Android [\d.]+; [^);]+|iPhone OS [\d_]+|Mac OS X [\d_]+)/.exec(ua) || ['?'])[0] + ' ' + ((/(Chrome|Version)\/\d+/.exec(ua) || [''])[0]);
    requestAnimationFrame(function tick(t) {
      requestAnimationFrame(tick);
      if (document.getElementById('gm-loader')) { last = from = t; return; }
      var gap = t - last;
      last = t;
      n++; all++;
      if (gap > 34) { slow++; bad++; }
      if (gap > worst) worst = gap;
      if (t - from < 1000) return;
      var fps = Math.round(n * 1000 / (t - from));
      if (fps < low) low = fps;
      d.textContent = 'fps ' + fps + '  min ' + low + '\nworst ' + Math.round(worst) + ' ms  slow ' + bad + '/' + all + '\n' + (wasm ? 'wasm' : 'js') + (window.crossOriginIsolated ? ' threads' : '') +
        '  ' + innerWidth + 'x' + innerHeight + ' @' + real + '>' + window.devicePixelRatio + '\n' + gpu + '\n' + os + (installed ? ' app' : ' web') + '\nview ' + innerHeight + '/' + (window.visualViewport ? Math.round(visualViewport.height) + '+' + Math.round(visualViewport.offsetTop) : '') + '/' + screen.height + ' y' + Math.round(scrollY) + ' tap ' + touch;
      from = t; n = slow = 0;
    });
  }
  function prompt() { ask.prompt(); ask = null; }
  function installPage(over) {
    var old = document.getElementById('gm-install');
    if (old) old.remove();
    var share = '<svg width="20" height="22" viewBox="0 0 20 22" fill="none" stroke="#0A84FF" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M10 14V2M6 5.5 10 1.8l4 3.7M6 9H3.5v11h13V9H14"/></svg>';
    var d = document.createElement('div');
    d.id = 'gm-install';
    d.innerHTML = '<img src="icons/Icon-192.png" alt=""><h1>' + T.title + '</h1><p>' + (mobile ? T.why : T.qr) + '</p>' +
      (mobile ? '' : '<div><img class="gm-qr" src="qr.svg" alt="QR"></div>') +
      '<button class="gm-btn" id="gm-go">' + T.install + '</button>' +
      '<ol>' + (iphone ? T.ios : T.droid).map(function (x) { return '<li><span>' + x.replace('{share}', share) + '</span></li>'; }).join('') +
      '</ol><button id="gm-later">' + (over ? T.close : T.later) + '</button>';
    document.body.appendChild(d);
    var b = d.querySelector('#gm-go'), steps = d.querySelector('ol');
    // iPhone has no way to install from a button, so it gets the steps straight away.
    onAsk = function () { b.style.display = !iphone && (mobile || ask) ? '' : 'none'; steps.style.display = iphone ? '' : 'none'; };
    onAsk();
    b.onclick = function () { if (ask) prompt(); else steps.style.display = ''; };
    addEventListener('appinstalled', function () {
      b.style.display = steps.style.display = 'none';
      d.querySelector('p').textContent = T.done;
    });
    d.querySelector('#gm-later').onclick = function () {
      if (over) { onAsk = function () {}; return d.remove(); }
      keep(session, 'gm-web', '1');
      location.reload();
    };
  }

  // Tapping the version on the loading screen turns the test on or off, also in the installed app.
  document.getElementById('gm-v').onclick = function () {
    try { if (localStorage.getItem('gm-test') === '1') localStorage.removeItem('gm-test'); else localStorage.setItem('gm-test', '1'); } catch (e) {}
    location.reload();
  };
  text.textContent = T.wait;
  setTimeout(function () { if (!started) return; if (document.getElementById('gm-loader')) text.textContent = T.slow; }, 6000);
  if (test) measure();
  if (mobile && !installed && !test && !keep(session, 'gm-web')) {
    installPage();
    if (!iphone) start(false);
  } else start(true);
})();
