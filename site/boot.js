(function () {
  var text = document.getElementById('gm-text');
  var FLAG = 'gm-phone-ready';
  var had = false;
  try { had = localStorage.getItem(FLAG) === '1'; } catch (e) {}
  function app() {
    var s = document.createElement('script');
    s.src = 'flutter_bootstrap.js';
    document.body.appendChild(s);
  }
  function stop(msg) {
    text.textContent = msg;
    var b = document.createElement('button');
    b.textContent = 'Try again';
    b.style.cssText = 'margin-top:16px;padding:12px 22px;border:0;border-radius:14px;background:#D9A184;color:#0A0A0A;font:inherit;font-weight:800';
    b.onclick = function () { location.reload(); };
    text.after(b);
  }
  function askFill() {
    var sw = navigator.serviceWorker.controller;
    if (!sw) return;
    var ch = new MessageChannel();
    var again = setTimeout(askFill, 60000);
    ch.port1.onmessage = function (e) {
      clearTimeout(again);
      if (!e.data) setTimeout(askFill, 60000);
    };
    sw.postMessage('fill', [ch.port2]);
  }
  if (!('serviceWorker' in navigator)) {
    return stop('Open this page in Safari or Chrome, not in a private tab.');
  }
  var started = false;
  function go() {
    if (started) return;
    started = true;
    try { localStorage.setItem(FLAG, '1'); } catch (e) {}
    if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(function () {});
    window.addEventListener('flutter-first-frame', function () { setTimeout(askFill, 3000); });
    app();
  }
  navigator.serviceWorker.addEventListener('controllerchange', go);
  navigator.serviceWorker.register('sw.js', { updateViaCache: 'none' }).catch(function () {
    if (!navigator.serviceWorker.controller) stop('Could not get ready. Check your connection and try again.');
  });
  if (navigator.serviceWorker.controller) go();
  setTimeout(function () {
    if (!started) stop(had ? 'Your data is safe, but the app could not open it.' : 'Could not get ready.');
  }, 20000);
})();
