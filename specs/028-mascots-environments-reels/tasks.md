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
- [ ] T017 [US3] Install with `adb install -r`, run `docs/architecture/native-manual-checklist.md`; commit with results
  - 2026-11-30, `Medium_Phone_API_37.0`: **not completed**. The emulator process crashed (exit
    139) three times (hardware GPU, software GPU, headless without audio). Seen before the crashes,
    on the installed debug build: Hôm nay shows the day sea at 16:37; the reel is full screen with
    title and "Vào học thôi"; three downward swipes reach "Đủ liều rồi". No checklist item under
    Blocking, Lifecycle or Events was run, and the intervention screen with the new Gret has not
    been seen on a device.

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
