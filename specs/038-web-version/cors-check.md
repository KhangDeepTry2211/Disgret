# CORS check for reel clips on the web (spec 038, FR-024)

Updated 2026-12-07. Result: **playback from the web build is not verified** (no host serves the
clips yet).

## How the app gets `REELS_BASE_URL`

It is a **build setting**, read at compile time. Nothing reads it at run time.

| Step | Where |
|---|---|
| Read | `lib/providers/reel_providers.dart`: `String.fromEnvironment('REELS_BASE_URL')`, exposed as `reelsBaseUrlProvider` (tests override it). |
| Supplied by | `--dart-define-from-file=firebase.env.json`, the same git-ignored file as the Firebase keys, or `--dart-define=REELS_BASE_URL=https://<project>.web.app`. |
| Template | `firebase.env.example.json` has the key with an empty value. |
| Used when | `https://`, or (not in a release build) `http://localhost` / `http://127.0.0.1` (`cloudEnabled`). Anything else means library clips are not offered. |
| Clip address | `<base>/<reel.url>`, where `reel.url` is `clips/<id>.mp4` in `assets/reels/reels.json` (187 cloud clips). |
| Files to host | `python tools/reels/pack.py` writes them to `reels-cdn/public/clips/` (git-ignored, about 580 MB), see `tools/reels/README.md`. |
| Publishing | by the lead: `firebase deploy --only hosting` from `reels-cdn/` (spec 035 T009, still open). Agents never deploy. |

State of this checkout: `firebase.env.json` has **no** `REELS_BASE_URL` key, so a build from it
offers no library clip. No other script, CI job or editor setting supplies the value.

## CORS

- `reels-cdn/firebase.json` **already sends** `Access-Control-Allow-Origin: *` (with
  `Content-Type: video/mp4` and a long cache) for `**/*.mp4`. No hosting change is needed for CORS
  if that file is what gets deployed. (The note of 2026-12-06 missed this; the folder is outside git.)
- The project's hosting address answered `404` for `/clips/k001.mp4` on 2026-12-06, also with an
  `Origin` header: the library is not published, so no response header could be observed.

## What the web does with it

- No address the app accepts: the return overlay offers only "Quay lại học".
- Address set but the clip fails to load (404, CORS, codec): the overlay says so and keeps
  "Quay lại học".
- The web build bundles no mp4 (`pubspec.yaml` lists the in-app clips for Android and iOS only), so
  it never falls back to a bundled clip.

## Local check (2026-12-07)

`tools/serve_reels.py` served the library to a profile web build in Chrome (another port, so a
cross-origin request). One clip played after "Xem reels lấy động lực" and the page returned to
Focus when it ended; details in `ui-diff.md`. This does not verify the real host.

## Still to do once the host has the clips

1. `curl -I -H "Origin: <web origin>" <REELS_BASE_URL>/clips/k001.mp4` expects `200`,
   `video/mp4` and `Access-Control-Allow-Origin`.
2. Build with the address and play one clip from the web build in Chrome: `curl` is not a browser.
