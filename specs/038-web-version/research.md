# Research: DisGret web v1 (038)

Facts found in the repository on 2026-12-06 and the decisions they lead to.

## R1 Where the repository stands for the web

- `web/` exists (default Flutter files: title "focus_app", placeholder description). `pubspec.yaml`
  has `web: false` only for the launcher-icon tool.
- `dart:io` is imported in `lib/app.dart` (`Platform`), `lib/providers/reel_providers.dart`,
  `lib/services/native_bridge.dart` and `lib/services/reel_store.dart`. `kIsWeb` guards exist in
  33 places. Reels already return `null` for the store on web and "play the address directly".
- Packages: `flutter_local_notifications` and `wakelock_plus` have no or limited web support, and
  `image_picker` web uses a file input. `firebase_auth`, `cloud_firestore`, `hive`, `video_player`,
  `fl_chart`, `flutter_svg` and `go_router` support the web.
- Fonts: the mobile app bundles Nunito and sets `GoogleFonts.config.allowRuntimeFetching = false`.
  Web needs Bricolage Grotesque and Be Vietnam Pro bundled the same way (OFL licence).
- **Decision**: the web app is a second entry widget (`DisGretWebApp`) chosen in `main.dart` when
  `kIsWeb`. It reuses data, repositories, providers and rules; it does not reuse the mobile
  screens or router. The mobile app is not touched except for that one branch.

## R2 Design source

`design/redesign-2026-12/web/*.png` are the source of truth for visuals. The exact CSS and the
Dizzy drawing code are in `web-boards-html.zip` (kept outside the repo and never shipped). From it:

- Tokens (light "fog", dark "abyss") match the prompt; the plan keeps them in `web_theme.dart`.
- Dizzy is drawn in a 130 × 130 viewBox: lamp, tail, body, belly, cheeks, eyes, brows, mouth and
  per-expression extras. Idle motion is eight small transform/opacity keyframes (float 3.4 s,
  lamp swing 2.8 s, glow 2.2 s, tail 2 s, blink 4.6 s, shake, steam, tears, sparkles, z, hop).
- The pill nav label expands in 220 ms (`grid-template-columns` 0fr → 1fr, opacity 160 ms); the
  press scale is `.97` in 160 ms with `cubic-bezier(.23,1,.32,1)`.
- **Decision**: port the drawing into Dart as SVG strings split into layers (static body, lamp,
  tail, eyes, extras). Flutter animates each layer with `Transform` and `Opacity` only, so the
  rule "only transform and opacity" holds. Accessories (headphones, round glasses, bow, graduation
  cap) are extra path layers taken from the shop and group boards.

## R3 Away detection on the web

- The browser tells a page when it becomes hidden or visible (Page Visibility), loses or gets
  focus, and is being closed. It tells nothing about other tabs.
- **Decision**: a thin service behind a small interface (`TabPresence`) with a browser
  implementation (through `package:web`, already a transitive dependency of Flutter) and a fake
  for tests. Time comes from the project clock provider so the away timer is testable.
- Away levels and the grace period come from the lead: under 1 min surprised, 1 to 5 min annoyed,
  over 5 min angry, grace 20 s, all in one config file.

## R4 Reels host and CORS

- `REELS_BASE_URL` is a build setting (ADR-0020). It is **not set** in the local
  `firebase.env.json`, and the default host `https://<project>.web.app` answers 404 with no CORS
  headers, because no static host is deployed yet.
- **Result**: CORS could not be verified in this session. A plain video element plays a
  cross-origin clip without CORS headers, but the clip list (manifest JSON) is fetched with
  `fetch` and needs `Access-Control-Allow-Origin`. If the host lacks it, the web build shows only
  "Quay lại học" (FR-024) and the lead is told. To be checked in phase 3.

## R5 Firestore reads on Spark (50k per day)

- A feed page is 20 photo documents plus 20 image documents when opened, so about 40 reads per
  open; without live listeners and with client caching a student who opens the feed 10 times a day
  costs about 400 reads. 125 such students fit in the daily quota. The group queue reads one claim
  list plus one proof per opened claim.
- **Decision**: paginate (20), cache by document id for the session and in memory for the day, no
  `snapshots()` on the feed, refresh by button. Counters like member count are stored on the group
  document, never counted by queries.

## R6 No TTL and no Functions

- Firestore TTL is not used (ADR-0019 did not verify it on Spark) and Functions need Blaze.
- **Decision**: the client hides expired moments; the poster's client deletes its own expired
  moments when it opens (as the phone does); the approving or rejecting admin deletes the proof in
  the same batch; a claimant can withdraw; the admin queue cleans proofs older than 14 days when it
  opens. Remaining risk: a proof nobody cleans stays stored until an admin opens the queue. An ADR
  records it (task 038-T003).

## R7 Constitution

The constitution 3.1.0 limits the product in ways this feature changes: Android only; the only
social feature is private photo sharing; only photos sent to friends may leave the phone; no
public counts. Groups, achievements, the grade-sheet photo and web as a product each need an
amendment (see `constitution-proposal.md`). The lead approved the spec but not yet the amendment.

## R8 Image handling in the browser

- The `image` package (already a dependency) re-encodes in pure Dart: simple but slow for a large
  photo on the main thread. Decision for phase 5: decode and resize through a canvas where
  available and fall back to the `image` package; to be settled in the plan of that phase.
- Re-encoding from pixels drops EXIF and location (ADR-0019).

## R9 Alternatives rejected

- Extending the mobile router and shell for the web: rejected, the layouts and navigation differ
  and it would risk the shipped Android flows.
- Putting the web palette into `AppColors`: rejected, that class holds the Sea glass palette used by
  Android and is already 2,267 lines; web tokens live in `web_theme.dart` (documented deviation,
  ADR in task 038-T002).
- Animating the theme reveal with a clip path: rejected, the rule allows only transform and
  opacity; the reveal scales a circle layer instead.
