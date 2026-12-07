# Reel library (spec 035, ADR-0020)

Most clips are not inside the app. They are served as static files and downloaded when needed.

## Pack the clips (anyone, offline)

```bash
python tools/reels/pack.py
```

Needs Python and `ffmpeg` (`scoop install ffmpeg`). It keeps the starter clips in `assets/reels/`,
moves every other original to `reels-cdn/originals/`, writes the files to host to
`reels-cdn/public/clips/` (clips over 8 MB are compressed to at most 720 px wide) and rewrites
`assets/reels/reels.json` with each clip's address, size and sha256. `reels_full.json` here is the
source of the labels. `reels-cdn/` is git-ignored: do not commit videos.

## Put them on Firebase Hosting (the lead; agents never deploy)

1. Install the tools once: `npm install -g firebase-tools`, then `firebase login`.
2. In the Firebase console of the project, open Hosting and click "Get started" (Spark plan,
   no card).
3. From the repository root:

```bash
cd reels-cdn
firebase use --add            # pick the project
firebase deploy --only hosting
```

4. The clips are now at `https://<project-id>.web.app/clips/<id>.mp4`. Build the app with that
   address, either in `firebase.env.json` (`"REELS_BASE_URL": "https://<project-id>.web.app"`) or
   `--dart-define=REELS_BASE_URL=...`:

```bash
flutter run --dart-define-from-file=firebase.env.json
```

Without the address the app offers only the starter clips.

## Try the clips on the web without publishing

```bash
python tools/serve_reels.py                     # terminal 1: http://127.0.0.1:8788
flutter run -d chrome --dart-define=REELS_BASE_URL=http://127.0.0.1:8788   # terminal 2
```

The server listens on this computer only and serves `reels-cdn/public` with the cross-origin header
and byte ranges. Only debug and profile builds accept this address (`flutter build web --profile`
for a built copy). Start a Focus session, leave the tab for more than 20 seconds, come back and
choose "Xem reels lấy động lực".

## Check

- `curl -I https://<project-id>.web.app/clips/k001.mp4` answers 200 with `video/mp4`.
- Cài đặt shows "Clip đã tải" after the first library clip has played.
- The free plan allows roughly 10 GB stored and 360 MB a day downloaded (check the console): enough
  for a class and a demo, not for many users. Moving to Cloud Storage or another host only changes
  `REELS_BASE_URL`.
- Re-hosting creators' clips is a copyright risk (ADR-0020): demo only.
