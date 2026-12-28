import 'package:web/web.dart' as web;

/// Tells the page that the app is ready to be shown, so it can take its loading screen away.
void appReady() => web.window.dispatchEvent(web.Event('gm-ready'));
