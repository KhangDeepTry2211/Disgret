---
description: "Task list for 028 mascots, environments and simple reels"
---

# Tasks: Mascots, Environments and Simple Reels

**Input**: `specs/028-mascots-environments-reels/`

**Tests**: requested (constitution V; widget tests for changed flows).

## Phase 1: Setup

- [x] T001 Copy `friend-*.svg` into `assets/mascots/friends/` without the metadata block, declare the folder in `pubspec.yaml` (research R1)
- [x] T002 `docs/decisions/0015-reels-swipe-within-bounded-dose.md`, amend ADR-0003 (status line), constitution principle I → 2.1.0, notes in specs 001 (FR-007) and 002 (FR-001, FR-004, FR-005, FR-007)

## Phase 2: US1 + US2 — Reels (P1) 🎯

- [x] T003 [US1] `lib/services/motivation_dose.dart`: phases and moves per data-model.md `MotivationDose.phase`, `MotivationDose.playlist`, `MotivationDose.index`; rewrite `test/motivation_dose_test.dart`
- [x] T004 [US1] `lib/widgets/reels_done_view.dart` (contracts/widgets.md); delete `lib/widgets/reel_end_card.dart`; strings in `lib/l10n/app_strings.dart`
- [x] T005 [US1] `lib/screens/motivation_screen.dart`: full-screen, title and "Vào học thôi" only, downward swipe with slide-in, semantics action, ReelsDone, records per research R3
- [x] T006 [US2] Restyle the distraction sheet in `lib/widgets/focus_feedback.dart` (strings to `app_strings.dart`)
- [x] T007 [US1] Rewrite `test/motivation_screen_test.dart` for the new flow (swipe, ≤3 / 1, ReelsDone, one button, records) and update flows in other tests that tapped "Bỏ qua" or end-card buttons
- [x] T008 Commit: format, analyze, test

## Phase 3: US3 — Mascots (P2)

- [x] T009 [P] [US3] `lib/widgets/mascot/gret_view.dart` (data-model.md `GretState`); remove `gret_svg.dart`; update users and tests
- [x] T010 [P] [US3] `lib/widgets/mascot/friend_view.dart` (data-model.md `FriendSpecies`)
- [x] T011 [US3] Guided tour uses `GretView` in `lib/widgets/tour/guided_tour_overlay.dart`
- [x] T012 [US3] `test/mascots_test.dart`: five states and eight friends, assets and Vietnamese labels, light and dark; commit

## Phase 4: US4 — Environments (P3)

- [x] T013 [P] [US4] `lib/widgets/environment/environment_scene.dart` and tokens in `app_theme.dart` (data-model.md `SceneKind`)
- [x] T014 [US4] Rename `NightBand` → `SeaBand` with `day` (research R2); Hôm nay picks day or night, status bar and header glass follow
- [x] T015 [US4] `test/environments_test.dart` (four kinds, motion off, no images; Hôm nay day/night); commit

## Phase 5: US3 — Native Reset Break

- [x] T016 [US3] `android/app/src/main/res/drawable/gret_away.xml` converted from the SVG; `GretGuardView.kt` draws it (research R4); `flutter build apk --debug`
- [x] T017 [US3] Install with `adb install -r`, run `docs/architecture/native-manual-checklist.md`; commit with results

  **Result, 2026-11-30**: `Medium_Phone_API_37.0` (API 37, emulator 37.2.13), debug build of
  `b3715d3` code. Every checklist item passed except "fresh install" (not run, see below).

  Gate before the run: `flutter pub get` ok; `dart format` 262 files, 0 changed; `flutter analyze`
  no issues; `flutter test` 1033 passed, 0 failed.

  Emulator crashes (the earlier "not completed" attempts):

  | Boot options (all cold boot, no snapshot) | Outcome |
  |---|---|
  | hardware or software GPU, headless without audio (earlier runs) | crashed, exit 139 |
  | `-gpu host`, Chrome open | ran, crashed when the session started from a reel |
  | `-gpu swiftshader_indirect -memory 2048`, Chrome closed | crashed at the same step |
  | `-gpu angle_indirect -memory 2048` | crashed while booting (0xC0000005) |
  | `-gpu host -memory 2048 -feature -HardwareDecoder` | **stable** for the whole run (35 min) |

  Windows Hypervisor Platform (WHPX) was usable. The crashes at session start happened while the
  app released the `c2.goldfish.h264.decoder`; disabling the emulator's hardware decoder (Android
  then uses `c2.android.avc.decoder`) avoided them. This points at the emulator's video decoder;
  the root cause is not proven. Three LDPlayer helper services could not be stopped (no admin).

  | Checklist item | Result |
  |---|---|
  | Fresh install | **not run**: it would erase the lead's test data (`adb install -r` used) |
  | Usage access and overlay granted from Cài đặt | pass (revoked first, granted in the UI) |
  | Notifications granted; denied: blocking still works | pass (no notification posted) |
  | Blocked apps include YouTube and Chrome | pass (TikTok, Facebook, Instagram not installed) |
  | YouTube → intervention; Chrome too | pass |
  | Wait 10, 15, 20, 25, 30 s | pass |
  | Reopening within 5 s counts as one block | pass |
  | Blocked app drawn over the intervention → shown again | pass (app relaunched over it) |
  | "Quay lại học" and Back → running session | pass |
  | "Xem 1 reel động lực" → after-distraction reel | pass (one reel, swipe does not move on) |
  | Break: no blocking; at the end intervention returns | pass (5 min, back after about 303 s) |
  | Tap on the break-ended notification → session | pass |
  | Ending the session stops the service | pass |
  | Swiping DisGret from recents stops the service | pass on a clean single run (note 1) |
  | Demo mode 3× for session and break, not the waiting time | pass (5-min break: 102 s) |
  | "Thử màn can thiệp": 3 choices, nothing recorded or started | pass |
  | Tiến độ counts match | pass (blocks 6 → 18; choices study 9, reel 5, break 3) |

  Also seen working, light and dark: Hôm nay day and night sea, full-screen reel with "Vào học
  thôi" back to the session, "Đủ liều rồi" with "Để sau", the distraction sheet, the intervention
  screen with the round Gret (its colours are fixed dark in both modes).

  Open observations, not fixed:

  1. A first swipe-from-recents attempt left the service running. The emulator then held extra
     DisGret tasks created by `adb am start`; the repeat with a launcher start passed.
  2. In the first session the after-distraction clip stopped before its last shot with the play
     icon showing, and finished only after a tap (seen three times). Four later runs with
     temporary logging ended correctly (`isCompleted`, no icon). Cause unknown; check on a phone
     (analysis under T021).
  3. A green strip showed at the right edge of videos with the software decoder; it was not seen
     with the hardware decoder.
  4. The intervention view's accessibility text still reads "Gret đang vây chắn trước app và thở
     cùng bạn" (`res/values/strings.xml`), although the fins are no longer drawn.

## Follow-ups from T017 (done with spec 029)

- [x] T020 Intervention accessibility text matches the round Gret
  (`res/values/strings.xml`: "Gret đang lo lắng và thở cùng bạn")
- [x] T021 Investigate observation 2 (clip stops early with the play icon). **Not fixed.**
  - Matching the failing screenshots against every frame of `r6.mp4`: two independent runs froze
    on the same frame, about 10.6 s into a 12.96 s clip (a third at about 8.3 s, weaker match,
    after injected drags). So the stop is not at the end: completion handling and the
    position-versus-duration check are not the cause. The four logged runs reached
    `isCompleted` and passed 10.6 s with `isPlaying` true and no buffering.
  - The app pauses a reel only on a tap, when it goes to the background, when its route is
    covered, or when it leaves; none was triggered on purpose in the untouched run. The log of
    the failing runs was not kept.
  - Hypotheses, unproven: (a) the emulator's software decoder stalls after the keyframe at
    10.0 s; (b) the platform pauses the player (audio focus or lifecycle) and `isPlaying` stays
    false. Next step: when it happens on a phone, keep `adb logcat` (audio focus, ExoPlayer
    state, activity lifecycle).
- [x] T022 Delete the unused `gret_front.xml`, `gret_tail.xml`, `gret_fin`, `gret_fin_outline`
  (no references in code or resources; `ic_stat_gret` stays). `specs/020-mascot-family/
  mascot_art.py` could regenerate the two drawables; it is history and was not changed.
  Fresh install and swipe-from-recents are left to the lead on a real phone.

## Phase 6: Polish

- [x] T018 README demo script and mapping, `docs/architecture/design-system.md`; goldens
- [x] T019 Full gate (format, analyze, test, goldens, `flutter build web`), record here; list old mascot assets still used
  - 2026-11-30: `dart format` 262 files, 0 changed; `flutter analyze` no issues; `flutter test`
    1033 passed (goldens included, 18 passed on their own); `flutter build web` and
    `flutter build apk --debug` succeeded. Web was built, not tried in a browser.
  - Old assets: every folder under `assets/mascot/` (layered Gret, `flat`, `soft`, the species and
    `outfits`) is still used through `MascotView` (Góc của Gret, sea map, café, session sea and
    desk, onboarding, quiz). Unused now: `res/drawable/gret_front.xml`, `res/drawable/gret_tail.xml`,
    colours `gret_fin` and `gret_fin_outline`. Still used: `ic_stat_gret` (reminders). Nothing
    deleted.

## Dependencies

Setup → Reels → Mascots → Environments → Native → Polish. T009/T010 and T013 are parallel.
