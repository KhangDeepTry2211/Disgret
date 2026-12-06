# Integration notes: `integration/2026-12`

Created 2026-12-06 from `origin/master` (`418e6a1`). Not merged into `master`; the project lead reviews
the pull request first.

## What is in the branch

| Order | Merged | Result of the three gates after the merge |
|---|---|---|
| 1 | `feature/026-design-system` (carries 016, 025) | format 0 changes, analyze clean, 931 tests pass |
| 2 | `feature/027-restyle-screens` | clean, 990 tests pass |
| 3 | `feature/028-mascots-reels` | clean, 1033 tests pass |
| 4 | `feature/029-gret-corner-achievements` | clean, 1033 tests pass |
| 5 | `feature/030-unified-world` | clean, 1048 tests pass |
| 6 | `feature/031-corner-achievements` | clean, 1063 tests pass |
| 7 | `feature/032-diji-nudges` | clean, 1100 tests pass |
| 8 | `feature/033-semester-goals` | clean, 1168 tests pass |
| 9 | `feature/034-friends-photo-sharing` | clean, 1247 tests pass |
| 10 | `feature/035-reels-library` | clean, 1271 tests pass |

"Gates" are `dart format --set-exit-if-changed lib test`, `flutter analyze` and `flutter test`, run
after every merge.

**Not merged:** `feature/036-diji-onboarding-reels` (waits for the lead's word, to be merged in one separate
step) and `feature/034-study-photos` (see below). `master` itself is not touched.

## Branch relationships found

- `master` (`418e6a1`) is **not** an ancestor of the chain. They split on 2026-11-21 (`99ca390`).
- The chain 016, 025, 026, 027, 028, 029, 030, 031, 032, 033 is one straight line.
- 034-friends-photo-sharing, 034-study-photos and 035-reels-library each start from 033 (`a3a5549`), so they
  are parallel. 036 starts from 035. `demo/034-pitch` starts from 034-friends and is not part of this branch.

## Decisions made while integrating

1. **`master` F1 to F3 are superseded, history kept (lead, 2026-12-06).** Master holds three commits of
   2026-11-22 ("Cài đặt Firebase", "Đăng nhập + đồng bộ Firestore", "Màn chào, đăng nhập, đăng ký, hồ sơ"). The chain
   re-did accounts under spec 016 and ADR-0013, with different files, and the constitution allows one auth
   service and one sync service. A trial merge of 026 into master conflicted in 27 files, including
   `auth_service.dart`, `app_router.dart`, `app_providers.dart`, `hive_boxes.dart`, `pubspec.yaml` and
   `firestore.rules`. The first merge commit therefore has two parents (master and 026) and the chain's tree.
   Dropped from the tree, still in history: `lib/screens/profile_screen.dart`, `lib/widgets/user_avatar.dart`,
   `lib/services/firebase_setup.dart`, `lib/services/sync_service.dart`, `test/auth_screens_test.dart`,
   `test/sync_test.dart`. If the lead still wants the F3 profile screen, it has to be rebuilt on the chain's
   `AuthService` and sync engine.
2. **`feature/034-study-photos` is skipped (lead).** It adds a different ADR-0019, "Study photos stay on the
   phone", while 034-friends-photo-sharing adds ADR-0019 "Bounded photo sharing between accepted friends", which
   amends ADR-0003 and ADR-0013. The two share a number and take opposite positions, so only the friends one is
   used. The branch is kept, not deleted.
3. **Merge of 035 (3 conflicts, both intents kept).**
   - `.gitignore`: both ignore lists kept (rules-test `node_modules`, firebase debug logs, `/reels-cdn/`).
   - `AGENTS.md` (network and privacy rules): now names the friend-sharing service and the ADR-0019 allow-list
     (034), and the read-only clip downloads from `REELS_BASE_URL` (ADR-0020, 035).
   - `pubspec.yaml`: `image` (034), `path_provider` and `crypto` (035), all kept. `pubspec.lock` re-resolved with
     `flutter pub get`.
   - The constitution stays at 3.0.0 (034). 035 did not touch it. ADRs 0018, 0019 and 0020 are all present.
4. **Local-only files.** `Claude outputs/`, `` source`.mp4 ``, `design/redesign-2026-11/*.zip`, the iOS icons
   50x50, 57x57 and 72x72 and `LaunchBackground.imageset/` are in `.gitignore`. The icons are not listed in
   `AppIcon.appiconset/Contents.json`, and nothing references `LaunchBackground` (the launch screen uses
   `LaunchImage`).

## Hive data and migrations

The code has no numbered Hive migration and no Hive type adapters: records are stored as maps with defaulted
fields. So there was no migration number to clash. Box names are distinct (`profile`, `goals`, `habits`,
`habit_logs`, `sessions`, `events`, `account`, `sync_meta`, `terms`, `milestones`, `milestone_photos`,
`friend_photos`; `reel_reactions` and `reel_comments` stay retired). Evidence: the app built from this branch
started on an existing install (made by older builds, including the retired boxes) and showed the old name,
streak and quiz answers.

## Checks on the emulator (`emulator-5554`, Pixel-like, API 37, `-gpu host -memory 2048 -feature -HardwareDecoder`)

Done, on 2026-12-06, debug build with `--dart-define-from-file=firebase.env.json`:

- Upgrade over data from an older build: opens, old data read (name "Bim", reasons, formats, tone).
- Start clip: a held "Giữ để Bắt đầu" opens the clip step and plays `r4`; "Vào học thôi" starts the session.
- Study session with demo mode on: timer runs, leave the app, after 5 minutes away Diji's notification
  "Bạn rời Focus 5 phút rồi" appears, tapping it returns to the session, distraction count 1; ending early shows the
  summary.
- Reset break: "Thử màn can thiệp" opens the intervention screen.
- Fresh install: onboarding starts at "Bạn muốn Gret gọi bạn là gì?" (11 steps).
- App data was backed up before and restored after; demo mode was turned off and checked.

**Not done:** the rest of onboarding and setting a term goal; the clip after a distraction (the Diji sheet did not
open from the notification; not seen); a real blocked-app interception (needs Usage access and overlay grants);
clips from the host (`REELS_BASE_URL` is not set); the friends tab. Spec 034 T027 stays **not run**: it needs
two test accounts and deployed Firestore rules, which only the lead can provide. The lead's `firebase.env.json` was
used to build, but nobody signed in and no account was created. The video showed a green strip on the right edge
on this emulator (hardware decoder is off); not checked on a phone.

## Pull request text (into `master`)

**Title:** Integrate the Nov-Dec 2026 redesign (specs 016 to 035) into master

**Summary**

- 016 optional online accounts (Firebase Auth + Firestore, ADR-0013); replaces the unmerged F1-F3 prototype on master.
- 025-027 navy design system and restyled screens (ADR-0016).
- 028 mascots, environments and the one-button clip screen (ADR-0015).
- 029-031 Gret's corner, achievements and the unified world.
- 032 Diji: rule-based nudges on the phone (ADR-0017).
- 033 semester goals, milestones and pearls from saved records (ADR-0018).
- 034 bounded photo sharing between accepted friends (ADR-0019, constitution 3.0.0).
- 035 reel library: clips served from a static host, cached on the phone (ADR-0020).

**ADRs:** `docs/decisions/` on master has none of the 20 files; all of 0001 to 0020 are new to master. The newest
are 0013 accounts backend, 0014 scheduled alarms, 0015 swipe within the dose, 0016 one art style, 0017 Diji, 0018 term
and milestone pearls, 0019 friend photo sharing, 0020 clip host (0012 and earlier cover the base app).

**How to run**

```bash
flutter pub get
flutter run --dart-define-from-file=firebase.env.json   # copy firebase.env.example.json first
dart format --set-exit-if-changed lib test && flutter analyze && flutter test
```

Without `firebase.env.json` the app works offline and the account and friends parts stay off. Without
`REELS_BASE_URL` only the 8 bundled clips are offered.

**What the project lead must do (agents never do these)**

1. Create or confirm the Firebase project; fill `firebase.env.json` (not committed).
2. `firebase deploy --only firestore:rules` for `firestore.rules` (friends and sync rules), after running the rules
   tests in `test/firestore_rules/`.
3. Pack and host the clips: `python tools/reels/pack.py`, then `firebase deploy --only hosting` from `reels-cdn/`;
   set `REELS_BASE_URL` in `firebase.env.json`.
4. Run spec 034 T027 on the emulator with two real test accounts and record the result.
5. Decide what to do with the F3 profile screen (dropped, see decision 1).
6. Review the clip catalogue labels (spec 036, still in progress) before any public release.

**Known risks**

- **Copyright:** the 195 reel clips are creators' videos re-hosted for a course demo (ADR-0020, ADR-0007). They must
  be replaced by licensed or self-made clips, or only linked, before any public release.
- **Students' personal data:** users may be under 18. The app stores study data and, with an account, syncs the
  ADR-0013 allow-list; friend sharing sends re-encoded photos (no EXIF or location) to accepted friends only. The
  constitution forbids storing a name, birth date, school, class, age or location. The privacy notice must stay
  accurate whenever a field is added.
- **Decree 356/2025/NĐ-CP:** named by the project lead as a legal constraint. This branch has not been checked
  against it; it needs a legal read (consent for minors, data stored outside Vietnam on Firebase, deletion rights)
  before launch.
- **Master history:** merging this branch drops the F1-F3 profile screen and its tests from the tree (still in
  history).
- **Test gaps:** the friends flow with real accounts, real blocked-app interception and hosted clips were not run in
  this integration.
