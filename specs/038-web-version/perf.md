# Web performance (spec 038, SC-008, T152)

Measured on 2026-12-07 on the development computer (Windows 11), Flutter 3.47.9, build
`flutter build web --release --no-web-resources-cdn` **without** account configuration.

## Method

A local static server with gzip and `Cache-Control: max-age=3600` (the Firebase Hosting default).
Chrome and Edge, a new profile for each run, DevTools network emulation 9 Mbit/s down, 1.5 Mbit/s
up, 170 ms latency, window 1440×900. The time is from navigation to the app's
`flutter-first-frame` event; a screenshot of the first run showed the Trang chủ heading, with its
fonts, at that point. Five runs; the repeat visit loads the page again in the same profile.

## Results

| Measure | Limit | Chrome (median of 5) | Edge (median of 5) |
|---|---|---|---|
| First visit, heading visible | 8 s | 4.86 s | 4.87 s |
| Repeat visit | 2 s | 0.64 s | 0.65 s |
| Transfer of the first load | 8 MB | 4.24 MB | 4.24 MB |

All requests went to the local server.

Largest transfers (compressed): `canvaskit/chromium/canvaskit.wasm` 2.08 MB, `main.dart.js`
1.39 MB, Bricolage Grotesque 256 kB, Nunito 130 kB (used by the Android theme, still bundled),
Roboto fallback 92 kB, four Be Vietnam Pro weights about 55 kB each.

No `BackdropFilter` or image blur in `lib/web/`; only box shadows (radius at most 40).

## Not measured

- A build with the Firebase web keys: it also loads the Firebase scripts from Google, so its first
  load is larger and slower than the numbers above.
- Real Firebase Hosting (brotli, CDN), a real slow network, a low-end computer, `--wasm`.
- Lighthouse and the performance panel (the first-frame event was used instead).
- Frame rate while using the app.
