# CORS check for reel clips on the web (spec 038, FR-024)

Date: 2026-12-06. Result: **could not be verified**.

- `REELS_BASE_URL` is not set in the local `firebase.env.json` (key absent), so the web build has no
  host to read from; the overlay offers only "Quay lại học" in that case, as FR-024 requires.
- The hosting address of the Firebase project answers `404` for `/clips/k001.mp4` (the first cloud clip
  in `assets/reels/reels.json`), also for a preflight request with an `Origin` header. The clip library
  is not published there, so there is no response to read cross-origin headers from.
- A plain `curl` is not a browser: it shows whether `Access-Control-Allow-Origin` is sent, not whether
  Chrome lets the page read the response.

What to do once a host has the clips:

1. If the web app is served from the same host as the clips (the same Firebase Hosting site), no
   CORS is involved.
2. Otherwise the host must send `Access-Control-Allow-Origin` for the web origin on `/clips/**`. On
   Firebase Hosting that is a `headers` entry in `firebase.json`. This repository has not been
   changed for it.
3. Re-run: `curl -I -H "Origin: <web origin>" <REELS_BASE_URL>/clips/k001.mp4` and, because that is
   not conclusive, play one clip from the web build in Chrome.

Side finding fixed in this phase: the first web build bundled the eight in-app mp4 files (14 MB),
against FR-024. `pubspec.yaml` now lists them for Android and iOS only; the web build has none, and
`flutter build bundle --target-platform=android-arm64` still contains all eight.
