# PR: DisGret web version v1 (spec 038)

`feature/038-web-version` → `integration/2026-12`

`integration/2026-12` was pushed first with the merges of specs 036 and 037, so this pull request
holds only the web work.

## Summary

DisGret now also runs in desktop browsers, with its own theme, router and screens under `lib/web/`.
It keeps the study loop (S1 start, S2 return after a distraction, S3 keep it up) and adds study
groups with achievements. It works without an account; data stays in the browser. Reset Break,
blocked-app detection and scheduled notifications stay Android only. The Firestore rules and
indexes of this branch are deployed to `disgret-qs8m` (lead's approval); the site is not hosted.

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
| 8 First run | Welcome, first goal, the phone's motivation questions and reel length, first plan; skippable, resumable, redone from Cài đặt; reminder card on Trang chủ |
| 8 Sổ theo dõi | Fix: a saved session kept offering to save and could lose its rating. Own address and links; leave days; tick today and yesterday; earlier months; the student's minutes goal; chart labels; fixed name column in narrow windows |
| Daily goal | "Số phút mỗi ngày" in Cài đặt on web and phone, synced with the account; goal line on the phone's chart |
| Final review | Text field edges at 3:1; no join or award time in friend-readable data; no Nunito on the web; start-up without the deprecated service worker |
| Narrow windows | Nothing is cut or squeezed at about 420 px: task rows, charts, the moment viewer and the member and claim dialogs |

The Android app changes in eight places: the save step of the introduction is shared with the web
and now also stores the daily minutes goal; Cài đặt gains "Số phút mỗi ngày"; the focus chart in
Tiến độ draws that goal; saving a Focus session again keeps its rating and note; reel
clips are declared per platform in `pubspec.yaml`;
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
| ADR-0013 (2026-12-08) | `daily_minutes_goal` added to the sync allow-list (lead's approval); both privacy notices name it |
| Constitution 3.2.0 | Web target and study groups |
| Constitution 3.2.1 | What accepted friends may read of a member (section II) |

Server side: `firestore.rules` only gains rules (no existing line is removed);
`firestore.indexes.json` gains the `awardCards` index.

## Checks

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed lib test` | 0 files changed |
| `flutter analyze` | No issues found |
| `flutter test` | 1720 of 1720 pass (Windows) |
| Firestore rules on the emulator | 71 of 71 |
| `flutter build web --release --no-web-resources-cdn` | Built |
| `flutter build apk --debug` | Built |
| Chrome against the emulators, group flow | Passed: invite, cover by mouse and keyboard, rejection, 14-day cleanup, approval, own and friend profile; no console error, no request to Google |
| Android emulator (API 37), build with the Firebase keys | Installed over the existing app; its 15 data files are byte-identical afterwards (it was not opened). On a temporary Android user: introduction, goal changed in Cài đặt, sign-up, one 1-minute Focus session rated 4 stars; phone statistics show it with the goal line |
| Same session on the real project, Chrome release build on `localhost` | Sổ theo dõi shows the tick, the mood "Tốt" and the goal line; a goal changed on the web reached the phone; no console error. The test account was then deleted in the app and its sign-in is refused |
| Chrome at 420 px, every page and dialog, light and dark | No layout error (debug build on in-memory test data; `ui-diff.md`) |
| Android smoke test (2026-12-08) | No regression from this branch; details below |
| Chrome, Sổ theo dõi (release build with test data) | Passed, no console error (`ui-diff.md`) |
| First load, Fast 4G (SC-008) | 4.8 s first visit, 0.7 s repeat, 4.11 MB (limits 8 s, 2 s, 8 MB); see `perf.md` |

## Real project (phase 8, 2026-12-08)

With the lead's approval, after the rules tests (71 of 71), only the rules and indexes were deployed:
`firebase deploy --only firestore:rules,firestore:indexes --project disgret-qs8m`. The existing web
app of the project was reused; Email/Password sign-in is on and `localhost` is an authorised domain.

A release web build with the web keys, served on `localhost`, was driven in Chrome with two made-up
accounts (the app plus test hooks and one seeded task, from a temporary entry file not committed):

| Step | Result |
|---|---|
| Sign up, share profile; sign in on a second browser | Passed; the task and the profile arrived |
| Sync | Passed; the other account is refused the private records |
| Friend request and accept | Passed (the other side shows it after "Làm mới") |
| Moment from Chrome's fake camera, reaction, sender sees who reacted | Passed |
| Group, invite by handle, second admin, claim with a made-up sheet, approval | Passed |
| Title, wearing the item, award card (new index), friend's profile view | Passed |
| Friend-readable documents: no date; group list holds name and colour only | Passed |
| Delete both accounts in the app | Passed; sign-in then fails, own data gone, the empty group closed |

Afterwards the test document paths were also deleted with the CLI. No other data was read.

## Android smoke test (2026-12-08)

Emulator `Medium_Phone` API 37, debug build with the Firebase keys at f61c071, on a temporary
Android user. One made-up account on the phone and one in Chrome on `localhost`, both on
`disgret-qs8m`; both were deleted in the app and their sign-in is refused. The temporary user was
removed, and the owner's 15 data files are byte-identical to the copy taken before (the owner's app
was not opened).

| Area | Result |
|---|---|
| Introduction, first run | Passed (11 pages, first goal) |
| Focus session with a nudge | Passed: the Dizzy preview and real "away" notifications arrived; summary and Tiến độ match |
| Friends | Passed: request and accept, photo each way, reaction each way, sender sees who reacted, a deleted photo leaves the web feed |
| Introduction redo and quiz redo | Passed: no second habit; daily goal, demo mode and sign-in kept; quiz result updated |
| Cài đặt | Passed: daily minutes goal (0 refused, 40 saved), Dizzy, Reset Break screens, account deletion |

The phone's photo was picked from the library: the emulator's camera app never returned a picture,
so taking a photo on the phone was not checked.

Native manual checklist (`docs/architecture/native-manual-checklist.md`), API 37:

| Item | Result |
|---|---|
| Setup: fresh data, permissions, YouTube and Chrome blocked | Pass (usage access and overlay granted with `appops`, not through the in-app buttons) |
| Notification permission denied once | Not run |
| Intervention on opening YouTube and Chrome; shown again when the app draws over it | Pass |
| Waiting time 10 / 15 / 20 s | Not timed |
| Reopening within 5 s counts once | Not run |
| "Quay lại học" returns to the session | Pass (Back key not run) |
| "Xem 1 reel động lực" | Pass |
| Break: nothing blocked, intervention again at its end | Pass |
| Break-ended notification opens the session | Pass |
| Ending the session stops the service | Pass |
| Swiping DisGret from recents stops the service | Pass |
| Demo mode shortens the clocks | Pass (that the waiting time is not shortened was not timed) |
| "Thử màn can thiệp": three choices, nothing recorded | Pass |
| Tiến độ counts blocks and choices | Pass |

Seen, older than the web work and left as they are:

- The introduction's first page still offers "Đã có tài khoản? Đăng nhập" to a signed-in student
  (spec 016).
- The clip notification is titled "Diji tìm được 1 clip cho bạn"; the app otherwise says "Dizzy"
  (spec 032).

Seen on the web and left as it is: a signed-in student who types `#/signup` still gets the sign-up
notice.

Screens and differences from the boards: `ui-diff.md`.

**CI:** the workflow now also runs for pull requests into `integration/2026-12`. It runs on Linux,
where the picture tests are skipped (`@TestOn('windows')`); they pass on Windows. The rules tests
are not part of CI.

**Review:** written by Claude under the project lead's phase reviews; no other person has reviewed
the code. `graphify` is not installed on the development computer.

## Not tested

- Spark quotas under real use; Firebase Hosting; any domain other than `localhost`.
- The load time of a build with the Firebase web keys. It also loads Firebase scripts from Google,
  so it loads slower than measured.
- On the real project: a rejected claim, the 14-day cleanup, report and block, password reset
  (checked against the emulators or by tests only). From the Android app against the deployed rules,
  only sync, friends, photos, reactions and account deletion were used.
- Firefox (not installed), Safari, phone browsers.
- A real screen reader. Flutter web needs its hidden "Enable accessibility" button pressed first.
- Touch dragging of the cover areas; a real webcam; iPhone HEIC files; a real grade sheet; a group
  of 150.
- On Android: milestones, semester goals, the shop, the map, groups, taking a photo with the camera,
  and a real phone. There are no instrumented Android tests in the repository. The existing signed-in
  app data on the emulator was not opened with this build.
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
- Mobile has no screen to review past mood ratings (out of scope); they are shown in Sổ theo dõi on
  the web.
- A daily minutes goal set in an earlier build of this branch syncs after the next save.

## Steps for the project lead before going live

1. Read the personal data protection law (Law 91/2025/QH15, Decree 356/2025/ND-CP) and record the
   outcome in an ADR. Required by the constitution before friend sharing reaches anyone outside the
   team; users may be under 18.
2. Done for this computer: the project's web app keys are in the git-ignored `firebase.env.json`
   (`accounts-dev.md`). Another computer needs the same three keys.
3. In Authentication, allow the domain the site will use (`localhost` is already allowed).
4. Rules and indexes are deployed (2026-12-08). Deploy them again after any change; the Android app
   uses the same project, so check friends on a phone.
5. Publish the reel clips (spec 035 T009) and set `REELS_BASE_URL`, or accept that the web offers no
   clip.
6. Build with `flutter build web --release --no-web-resources-cdn
   --dart-define-from-file=firebase.env.json`. `firebase.json` has no hosting section for the app:
   choose where to host it, apart from the clip host.
7. On the live build, before inviting anyone: sign up, add a friend, post a moment, run one claim
   with a made-up grade sheet, delete an account, and time the first load.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
