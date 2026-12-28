# GymMane on the phone

Based on GymMane by InlitX (https://github.com/InlitX/GymMane), version 2.10.0. Modified 2026-12-28.
GPL-3.0: see LICENSE, ADDITIONAL_TERMS.md and CREDITS.md.

The official web app, changed to run from the Home Screen with no server: data and photos stay on
the phone and it opens offline.

- `site/` is what gets published. On Vercel, import the repository and press Deploy; `vercel.json` sets the rest.
- `src/` holds the changes: `sw.js` (storage and offline), `boot.js` (start-up), `text.json` (wording).
- Rebuild: unpack `gymmane-selfhost-linux-x64.tar.gz` from the GymMane 2.10.0 release, then
  `node build.mjs <unpacked>/gymmane/web`.
- Test: `node test/run.mjs` (needs Playwright).
- Publish: commit `site/` to the `gh-pages` branch. Installed phones download the new version by themselves.
- Chrome uses the WASM build, Safari the JavaScript one with snow and blur off at first (both are in the app's settings).
