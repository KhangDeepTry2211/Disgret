# PR: DisGret web version v1 (spec 038)

`feature/038-web-version` → `integration/2026-12`

**Before opening it:** the local `integration/2026-12` has 19 commits (specs 036 and 037) that
`origin/integration/2026-12` does not. Push `integration/2026-12` first, or this PR will show them
as its own. Against the local branch the merge is a fast-forward; against `origin` it also merges
without conflicts (checked with `git merge-tree`).

## Summary

DisGret now also runs in desktop browsers, with its own theme, router and screens under `lib/web/`.
It keeps the study loop (S1 start, S2 return after a distraction, S3 keep it up) and adds study
groups with achievements. It works without an account; data stays in the browser. Reset Break,
blocked-app detection and scheduled notifications stay Android only. Nothing is deployed.

| Phase | Delivered |
|---|---|
| 0 Spec | Spec, plan, research, data model, Firestore contract, constitution proposal, tasks |
| 1 Foundations | Web theme (light and dark), bundled fonts, rail and pill nav, narrow layout below 900 px, Dizzy art with expressions and accessories, ADR-0024 to 0026 |
| 2 Core screens | Trang chủ, Focus (survives reload), Kế hoạch, Thống kê, Sổ theo dõi, Cửa hàng, settings, all on local data |
| 3 Return | Tab-away detection with a 20 s grace period, tab title and icon, Dizzy overlay by time away, optional notification, local away log, one reel clip then back |
| 4 Accounts | Web sign-up with the "13 or older" question, sign-in, sync of the existing allow-list, share profile |
| 5 Friends | Requests by handle, camera or file capture (200 KB, no EXIF), 24 h moments, one page of 20, private reactions, report and block |
| 6 Groups | Create, invite, join, admins; claims with typed grades and a redacted photo (300 KB); review by another admin; titles, items and an award card; profiles friends can open |
| 7 Hardening | Offline, empty and error states; keyboard, focus order, contrast and reduced motion; performance; README demo script |
| Final review | Text field edges at 3:1; no join or award time in friend-readable data; no Nunito on the web; start-up without the deprecated service worker |

The Android app changes in four places: reel clips are declared per platform in `pubspec.yaml`;
Nunito is loaded at start-up instead of being declared as a font; `lib/main.dart` branches to the
web app; shared friend and account code gained what the web needs.

## Decisions of the project lead

- Spark plan: no Cloud Functions, no Storage, no TTL. Images are JPEG bytes in Firestore (moments
  200 KB, proof 300 KB). Approval is one client batch checked by rules.
- Groups: at least 2 admins before the first claim, at most 5; at most 150 members; the creator is
  the first admin; a group page shows the member count and no other count. No "2/3 môn" progress.
- Claims nobody reviews close after 14 days, when an admin opens the group.
- Award card: friends of the winner only.
- Accepted friends see a member's group names, title names and items; never grades, entries, proofs
  or the join time.
- Redaction: header lines start covered; the claimant confirms every area on the full-size picture;
  admins can reject with "Chưa che hết thông tin".
- Accessibility over the boards: darker warning colour, outlined off switch, text field edges at
  3:1.
- No message box in the feed; three private reactions.
- Away levels at 1 and 5 minutes after the grace period. Reels come from the spec 035 library; the
  web bundles no clip.
- No deploy and no preview channel from agents.

## ADRs and constitution

| Record | Change |
|---|---|
| ADR-0024 (new) | Web theme, fonts and entry |
| ADR-0025 (new) | Web social data on Spark: groups, claims, proofs, profile visibility, remaining risk |
| ADR-0026 (new) | Web as a supported target; supersedes ADR-0001 in part |
| ADR-0001, 0013, 0019, 0020 | Pointers and notes for the web |
| Constitution 3.2.0 | Web target and study groups |
| Constitution 3.2.1 | What accepted friends may read of a member (section II) |

Server side: `firestore.rules` only gains rules (no existing line is removed);
`firestore.indexes.json` gains the `awardCards` index.

## Checks

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed lib test` | 0 files changed |
| `flutter analyze` | No issues found |
| `flutter test` | 1652 of 1652 pass (Windows) |
| Firestore rules on the emulator | 71 of 71 |
| `flutter build web --release --no-web-resources-cdn` | Built |
| `flutter build apk --debug` | Built |
| Chrome against the emulators, group flow | Passed: invite, cover by mouse and keyboard, rejection, 14-day cleanup, approval, own and friend profile; no console error, no request to Google |
| Android emulator (API 37, read-only boot) | The debug build starts and draws Nunito; no other screen was walked |
| First load, Fast 4G (SC-008) | 4.8 s first visit, 0.7 s repeat, 4.11 MB (limits 8 s, 2 s, 8 MB); see `perf.md` |

Screens and differences from the boards: `ui-diff.md`.

**CI:** this branch has never been pushed, so CI has not run on it. CI runs on Linux. The picture
tests say "Windows only", but most of them, the web ones included, have no skip, so they may fail
there. CI has no pull-request trigger for `integration/2026-12`.

**Review:** written by Claude under the project lead's phase reviews; no other person has reviewed
the code. `graphify` is not installed on the development computer.

## Not tested

- Anything on a real Firebase project: deployed rules and indexes, Spark quotas under real use,
  Firebase Hosting.
- A web build with the Firebase web keys. It also loads Firebase scripts from Google, so it loads
  slower than measured.
- Firefox (not installed), Safari, phone browsers.
- A real screen reader. Flutter web needs its hidden "Enable accessibility" button pressed first.
- Touch dragging of the cover areas; a real webcam; iPhone HEIC files; a real grade sheet; a group
  of 150.
- The Android app beyond its start screen, including friends on the phone after these changes.
- Reel playback on the web: no host serves the clips yet (`cors-check.md`).
- A start while a request fails: the page keeps "Đang mở DisGret…" and has no retry. Two such starts
  of the fixed build while measuring are unexplained (`perf.md`).
- Reloading the app while offline (not supported).
- Low-end computers, `--wasm`, Lighthouse, frame rate.
- The README demo script has not been rehearsed from start to end.

## Known limits

- No TTL: a proof nobody cleans stays until an admin opens the group.
- Grades are typed by the student and approval is a visual match, not proof.
- Covering is by hand; the app does not find names in the picture.
- A friend learns when a title was earned while its 24 h card lives. A friend who is also in the
  same group sees join times in the member list, as every member does.
- A renamed group updates for friends only when its owner opens the groups or profile page.
- A web page cannot see other tabs; it only knows whether its own is visible.

## Steps for the project lead before going live

1. Read the personal data protection law (Law 91/2025/QH15, Decree 356/2025/ND-CP) and record the
   outcome in an ADR. Required by the constitution before friend sharing reaches anyone outside the
   team; users may be under 18.
2. Create a Firebase **web app** in the project and put `FIREBASE_WEB_API_KEY`,
   `FIREBASE_WEB_APP_ID` and `FIREBASE_WEB_AUTH_DOMAIN` into the git-ignored `firebase.env.json`
   (`accounts-dev.md`).
3. In Authentication, allow the domain the site will use.
4. Review `firestore.rules`, then deploy rules and indexes. The Android app uses the same project.
5. Publish the reel clips (spec 035 T009) and set `REELS_BASE_URL`, or accept that the web offers no
   clip.
6. Build with `flutter build web --release --no-web-resources-cdn
   --dart-define-from-file=firebase.env.json`. `firebase.json` has no hosting section for the app:
   choose where to host it, apart from the clip host.
7. On the live build, before inviting anyone: sign up, add a friend, post a moment, run one claim
   with a made-up grade sheet, delete an account, and time the first load.
