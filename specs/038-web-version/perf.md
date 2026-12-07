# Web performance (spec 038, SC-008, T152)

Measured on 2026-12-07 on the development computer (Windows 11), Flutter 3.47.9, build
`flutter build web --release --no-web-resources-cdn` **without** account configuration, after the
final fixes of phase 7.

## Method

A local static server with gzip and `Cache-Control: max-age=3600` (the Firebase Hosting default),
keeping idle connections open. Chrome and Edge, a new profile for each run, DevTools network
emulation 9 Mbit/s down, 1.5 Mbit/s up, 170 ms latency, window 1440×900. The time is from
navigation to the app's `flutter-first-frame` event; a screenshot of the first run of phase 7
showed the Trang chủ heading, with its fonts, at that point. The repeat visit loads the page again
in the same profile.

## Results

| Measure | Limit | Chrome (median of 5, steady over 6 further sets) | Edge (median of 5) |
|---|---|---|---|
| First visit, heading visible | 8 s | 4.8 s | 4.7 s |
| Repeat visit | 2 s | 0.7 s | 0.7 s |
| Transfer of the first load | 8 MB | 4.11 MB | 4.11 MB |

All requests went to the local server.

Largest transfers (compressed): `canvaskit/chromium/canvaskit.wasm` 2.08 MB, `main.dart.js`
1.39 MB, Bricolage Grotesque 256 kB, Roboto fallback 92 kB, four Be Vietnam Pro weights about
55 kB each. Nunito (130 kB), the phone's font, is no longer part of the web build.

No `BackdropFilter` or image blur in `lib/web/`; only box shadows (radius at most 40).

## Starts that never drew (found and fixed)

On a slow link some first visits stayed on "Đang mở DisGret…": the browser cancelled the request
for `assets/FontManifest.json` (`net::ERR_ABORTED`) and the engine does not retry.

| Start-up script | Slow link made by | Failed starts |
|---|---|---|
| Flutter's default (registers its deprecated service worker) | DevTools emulation | 2 of 7, 2 of 18, 2 of 23 |
| Default | the server | 2 of 11 |
| Default, with Nunito still declared | DevTools emulation | 2 of 37 |
| No service worker (`web/flutter_bootstrap.js`) | the server | 0 of 60, and 0 of 50 on a patched copy |
| No service worker | DevTools emulation | 0 of 60, and 0 of 45 while timing |

The failure was there before the final fixes. Removing the service worker removed it in these
runs; the exact mechanism inside the browser was not traced. The first measurement of phase 7 did
not show it in its ten starts.

Two further starts of the fixed build did not draw while measuring and are **not explained**: one
first run of a Chrome set just after its server started, and one (a WebAssembly `TypeError`) at the
moment the test server reached its time limit and stopped.

## Not measured

- A build with the Firebase web keys: it also loads the Firebase scripts from Google, so its first
  load is larger and slower than the numbers above.
- Real Firebase Hosting (brotli, CDN, HTTP/2), a real slow network, a low-end computer, `--wasm`.
- Lighthouse and the performance panel (the first-frame event was used instead).
- Frame rate while using the app.
- A start with a failing network: the page then keeps the loading line, with no retry button.
