# Tasks: Friends — study photo sharing (spec 034)

Documents: [spec](spec.md), [plan](plan.md), [research](research.md), [data model](data-model.md),
[rules contract](contracts/firestore-rules.md), [UI contract](contracts/friends-ui.md),
[quickstart](quickstart.md). Tests are required by the request.

## Phase 1: Setup

- [x] T001 Approved constitution 3.0.0, ADR-0019, ADR-0018 amendment 1, spec and follow-up documents (`.specify/memory/constitution.md`, `docs/`, `AGENTS.md`)
- [x] T002 Add the `image` dependency in `pubspec.yaml` (research R4)

## Phase 2: Foundational (blocks every story)

- [x] T003 [P] Records in `lib/data/models/friends.dart` per data-model.md (`shareProfiles.shareName`, `shareProfiles.username`, `shareProfiles.inviteCode`, `shareProfiles.worn`, `friendships.status`, `photos.to`, `photos.kind`, `photos.minutes`, `photos.category`, `photos.caption`, `photos/{id}/reactions.kind`, `publicMilestones.achievedAt`, `confirmRequests.status`, `reports.reason`)
- [x] T004 Pure rules in `lib/data/friends_rules.dart` per data-model.md "Rules in pure code", with `test/friends_rules_test.dart` (two-way friendship, 30 friends, 24-hour filter, feed limit, daily limit, labels from saved sessions and milestones, report hiding, block, request expiry)
- [x] T005 [P] Image preparation in `lib/services/photo_prep.dart` with `test/photo_prep_test.dart` (data-model.md `photos/{id}/blob/image.data`: ≤ 204,800 bytes, long side ≤ 1080, upright, no EXIF or GPS)
- [x] T006 Interface and errors in `lib/services/friends_store.dart`; in-memory fake in `test/fakes/fake_friends_store.dart` that refuses what the rules refuse
- [x] T007 Box `friend_photos` in `lib/data/hive_boxes.dart` and `lib/data/repositories/friend_photo_repository.dart`
- [x] T008 Actions in `lib/services/friends_service.dart` (join, add, send, feed, react, expiry cleanup, report, block, milestones, delete all) with `test/friends_service_test.dart`
- [x] T009 `firestore.rules`, `firestore.indexes.json`, `firebase.json` per contracts/firestore-rules.md and data-model.md (`friendPrivate.over13`, `photos.to`, `photos.caption`, `photos.createdAt`, `photos.expiresAt`, `photos/{id}/blob/image.data`); `users/{uid}` block unchanged
- [x] T010 Rules tests in `test/firestore_rules/` and run them in the Firebase emulator
- [x] T011 Firestore implementation `lib/services/firestore_friends_store.dart` (research R1: `permission-denied` is not a sign-in problem)
- [x] T012 Providers in `lib/providers/friends_providers.dart`; shared-data erase before account deletion in `lib/services/sync_engine.dart` and `lib/providers/account_providers.dart`, with a test in `test/sync_engine_test.dart`

## Phase 3: US1 Turn friend sharing on (P1) — MVP

Independent test: a signed-in user sees the tab, agrees, picks names; a guest sees nothing.

- [x] T013 [US1] Fourth tab and `/friends*` routes in `lib/router/app_router.dart` and `lib/screens/main_shell.dart`
- [x] T014 [US1] Consent screen in `lib/screens/friends/friends_consent_view.dart` (13+, share name, username, legal wording in `lib/l10n/app_strings.dart`)

## Phase 4: US2 Friends (P1)

Independent test: two fake users add and accept each other; remove and block work.

- [x] T015 [US2] Manage screen in `lib/screens/friends/friends_manage_screen.dart` (code, add, requests with report and block on each, friends, blocked)

## Phase 5: US3 Take and send (P1)

Independent test: after a saved session a photo is sent with the app-made label.

- [x] T016 [US3] Post screen in `lib/screens/friends/friends_post_screen.dart` (camera or gallery, label, caption, recipients, document reminder, retry)
- [x] T017 [US3] "Khoe khoảnh khắc" entry on `lib/screens/summary_screen.dart`

## Phase 6: US4 Feed and reactions (P1)

Independent test: the feed shows only friends' unexpired photos, at most 20, then the closing card.

- [x] T018 [US4] Feed in `lib/screens/friends/friends_screen.dart` and `lib/widgets/friends/`

## Phase 7: US6 Report and block (P1)

- [x] T019 [US6] Report and block sheet in `lib/widgets/friends/report_sheet.dart`, used on photos, profiles, friend requests and confirmation requests

## Phase 8: US5 Profiles and my photos (P2)

- [x] T020 [US5] My profile and a friend's profile in `lib/screens/friends/friend_profile_screen.dart` (Khoảnh khắc, chosen milestones, delete a photo; own streak, pearls, weeks since `friendPrivate.consentAt`)

## Phase 9: US7 Friend confirms a milestone (P2)

- [x] T021 [US7] `Milestone.friendConfirmedAt` in `lib/data/models/milestone.dart` and 30 pearls in `lib/data/goal_rewards.dart`, tests in `test/goal_rewards_test.dart` first
- [x] T022 [US7] Ask, answer and "Khoe với bạn bè" / "Giữ riêng tư" in `lib/screens/milestones/milestone_done_screen.dart` and the manage screen (report and block on each confirmation request)

## Phase 10: Polish and checks

- [x] T023 Widget flows in `test/friends_flow_test.dart` (guest hidden, consent, add and accept, post, feed, react, report, block, confirm)
- [x] T024 Light and dark goldens in `test/goldens/friends_golden_test.dart`; look at each picture
- [x] T025 README (feature, demo script, map, limitation), `docs/architecture/data-model.md`, `.gitignore`
- [x] T026 Gate: `dart format`, `flutter analyze`, `flutter test`, rules tests; record results here
- [ ] T027 Android emulator with two accounts per quickstart.md (needs `firebase.env.json`, test accounts and deployed rules from the lead); record real results here. **Still open**: two real-project runs (2026-12-06, below) passed their steps. Not done: the photo's removal after 24 h; the "Thử lại" button during a real network failure; a look in the Firebase console at what is left of the deleted accounts; that the confirming friend earns no pearls; that a confirmation stays on the phone after the friend deletes the account

## Dependencies

T002 → T003–T005 → T006–T008 → T009–T011 → T012 → US1 → US2 → US3 → US4 → US6 → US5 → US7 →
polish. T003 and T005 can run in parallel. T027 depends on the lead.

## Strategy

MVP is US1 + US2 (join and make friends). Commit after each phase with its task IDs; keep analyze
and tests green.

## Results (2026-12-01)

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed lib test` | pass (334 files, 0 changed) |
| `flutter analyze` | pass, "No issues found!" |
| `flutter test` | pass, 1245 tests (goldens ran on Windows) |
| `npm test` in `test/firestore_rules/` (Firebase Emulator, `demo-disgret`) | pass, 36 tests |
| `flutter build apk --debug` | built; merged manifest has no CAMERA permission |
| T027 emulator with two accounts | **not run**: no `firebase.env.json`, no test accounts, rules not deployed |

Not covered by any run so far:

- `firestore_friends_store.dart` and `firebase_auth_service.dart` against a real or emulated
  backend (Dart tests use fakes; rules tests are JavaScript that mirrors the app's queries);
- the composite index (the emulator does not enforce indexes);
- the phone camera, gallery, EXIF removal on a real camera file, and speed of image preparation;
- the screens on an Android emulator or phone, and TalkBack;
- web: capture button visibility and file picking;
- SC-005 (consent to first request in under 2 minutes);
- GitHub CI (this branch is not pushed).

## Emulator check against local Firebase emulators (2026-12-01, part of T027)

Medium_Phone_API_37.0 (`-gpu host -memory 2048 -feature -HardwareDecoder`), a temporary build with
its own application id, talking to the local Auth and Firestore emulators (`demo-disgret`) with
`firestore.rules`. Account A was used on the screen; account B was a script doing the same writes
and queries as the app. **No real Firebase project was used**, so T027 stays open.

| Step | Result |
|---|---|
| Normal build installed over the existing app (`adb install -r`) | runs, 3 tabs, data kept |
| Sign-up with the new privacy paragraph, first sync | pass |
| Fourth tab; consent; taken username refused; join | pass |
| Request from B, accept on screen | pass |
| Focus session under 5 minutes | summary offers no "Khoe khoảnh khắc" (correct) |
| Focus session of 5 min 56 s, "Khoe khoảnh khắc" | label "Vừa học 5 phút" |
| System camera (no permission asked), send with caption | B received JPEG 810×1080, 39,499 bytes, no EXIF |
| Gallery picture 8.2 MB with GPS and camera name | B received 1080×720, 182,072 bytes, no EXIF or GPS |
| Feed shows B's photo, react; B's reaction shown to A by name | pass |
| Milestone (clock moved 3 days, then restored), ask B, B confirms | 30 pearls, "Bạn bè đã xác nhận" |
| Show milestone to friends | record written |
| Report photo | hidden at once, report saved |
| Block, unblock, add again | B refused profile, feed and request; unblock did not re-add |
| Delete account A | no record of A left online; B's data kept; A's sign-in removed |

Found:

- While the clock was 3 days ahead the app deleted one of A's photos that was less than an hour old
  (documented limitation "phone clock ahead"). A refusal in the log showed a delete of a photo that
  no longer existed, which stopped the rest of the background work; fixed, with two tests (a photo
  already gone is skipped, two cleanups run as one). Why A's second photo stayed online in that run
  was not established.
- Two Focus sessions ended after about 2 minutes while no command was being sent; a later
  uninterrupted session, with touches recorded, ran normally.

Not checked: a real Firebase project and its index, a real phone, a refused camera, web, offline,
24-hour expiry in real time, dark mode and TalkBack on the device.

Gate after the fix: format pass, analyze "No issues found!", `flutter test` 1247 pass, rules tests
36 pass, debug APK built.

## Real-project run (2026-12-06, part of T027, still open)

Project `disgret-qs8m`, rules and indexes deployed by the lead. Medium_Phone_API_37.0
(`-gpu host -memory 2048 -feature -HardwareDecoder`), debug build from `integration/2026-12` with
`--dart-define-from-file=firebase.env.json`, installed with `adb install -r`. Three throw-away
accounts (`disgret.t027a/b/c@example.com`), none of them the lead's. A and B were driven on the
screen (one at a time, signing out in between); C and the read checks used the Auth and Firestore
REST APIs with the accounts' own tokens.

| Step | Result |
|---|---|
| Friends tab after the rules deploy | pass: the consent screen opens, the "Cần kết nối mạng" error is gone. Before the deploy Firestore answered `PERMISSION_DENIED` on `friendPrivate/{uid}` and the screen said "no network" |
| A and B sign up, consent, join with a username | pass |
| B invites A by username, A sees the request and accepts | pass |
| A finishes a 5-minute Focus session, posts a photo to B (gallery picture) | pass; profile shows "Vừa học 5 phút" |
| B sees the photo, reacts "Cháy quá" | pass |
| A sees who reacted (TestB, Cháy quá) | pass |
| B reports the photo | pass on screen: the photo disappears for B. The report document was not looked at in the console |
| A blocks B | pass: B's feed and list are empty, B's invite to A answers "Không gửi được lời mời cho người này." A's block list shows B as "Người dùng" |
| A unblocks B | pass; the friendship is not restored (list stays "Chưa có ai") |
| A deletes the photo | pass: a REST query for A's photos returns none |
| Not a friend cannot read the photo: B (blocked) and C (never a friend) read the photo, its `blob/image`, and list `photos` | all HTTP 403; unsigned read also 403 |
| Delete accounts A and B in the app, delete C by REST | sign-in with each returns `INVALID_LOGIN_CREDENTIALS` |

Not run:

- Milestone, ask a friend to confirm, 30 pearls (step 8): not attempted in this run;
- the photo's removal after 24 hours: needs a day of waiting. The rules refuse reads after
  `expiresAt`, and the owner's app deletes expired photos on opening; neither was seen live;
- that no data of A and B is left online after the deletion: the client cannot read those
  documents, so the lead must check in the Firebase console (`shareProfiles`, `usernames`,
  `inviteCodes`, `photos`, `friendships`, and the report documents, which are kept by design);
- "Thử lại" on the offline screen with a real network failure.

Test accounts: all three were deleted. Correction (2026-12-06): the report B filed was deleted with
B's account (a reporter's own reports go with the account), so no report from this run remains; an
earlier version of this line said it might.

## Real-project run 2: milestone confirmed by a friend, ADR-0018 amendment 1 (2026-12-06, part of T027)

Same project, emulator and kind of accounts as run 1 (new throw-away `disgret.t027a/b@example.com`).
A was driven on the screen. B's side was a script using B's own token and the same write the app
makes (`status` and `respondedAt`), because milestones live only on the phone and signing A out to
sign B in would erase them (ADR-0018 limit). The emulator clock was moved forward 3 days with
`cmd alarm set-time` (a milestone can be marked achieved only 3 days after it was made) and put
back to the real time afterwards.

| Step | Result |
|---|---|
| A creates "Moc1" and "Moc2"; the screen says "Đánh dấu được từ 09/12/2026" | pass |
| Clock +3 days, app restarted, both marked achieved on 09/12/2026 (same Monday-to-Sunday week), A asks B to confirm each | pass: "Đang chờ TestB xác nhận" |
| Pearls before any confirmation | 20 (10 + 10) |
| B sees the 2 pending requests and confirms both | pass, HTTP 200 |
| B answers the same two requests a second time | refused, HTTP 403 `PERMISSION_DENIED` (the rule needs `status == 'pending'`) |
| A opens the app: milestone cards | Moc1 +30 and "Bạn bè đã xác nhận", Moc2 +10; pearls on the profile **40** |
| Weekly cap | 30 + 30 = 60 is cut to 40, and the cut falls on the later record, as the ADR orders it; the week's total did not go down compared with the 20 before |
| Once only | the confirmed milestone shows no new "ask" button; B's second answer is refused |
| Recomputed from the records | app force-stopped and started again: still 40 and still +30 and +10 |
| Posting a photo while the clock was 3 days ahead | refused on screen: "Chưa gửi được. Kiểm tra mạng và giờ trên máy rồi bấm Gửi lại." (the rule on `expiresAt` uses the server time; this is the intended behaviour). After the clock was put back the same send worked |

Not run: the confirming friend earning nothing (B's pearls were not read); a confirmation kept
after the friend deletes the account (the app already saved it before B was deleted; it was not
re-read afterwards).

Test accounts A and B were deleted in the app afterwards (sign-in returns `INVALID_LOGIN_CREDENTIALS`).

## Online data after deleting an account (2026-12-06)

Code review: `specs/034-friends-photo-sharing/account-deletion-audit.md`. Real-project evidence,
read as B (a consented friend) after A deleted the account in the app:

| Record of A | After deletion |
|---|---|
| `usernames/t027_a` | 404 (it was 200 before) |
| `inviteCodes/<A's code>` | 404 (it was 200 before) |
| `friendships` of B | none left (one before) |
| `confirmRequests` from A to B | none left (2 before) |
| A's photo | **not read directly**: B was refused the listing (403) once the friendship was gone, so a deleted photo and a hidden one look the same from B |
| `shareProfiles`, `friendPrivate`, `blocks`, `reactionsGiven`, `publicMilestones` | not readable by anyone but the owner or a friend; **not verified**, to be checked in the Firebase console |
