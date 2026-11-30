---
description: "Task list for 030 unified world"
---

# Tasks: One World

**Input**: `specs/030-unified-world/`  **Tests**: requested.

## Phase 1: Setup

- [x] T001 Inventory of old mascots and scenery in `specs/030-unified-world/research.md`
- [x] T002 Outfit mapping table in `specs/030-unified-world/research.md` (lead approved)
- [x] T003 `docs/decisions/0016-one-art-style.md`

## Phase 2: US1 + US2 mascots (P1)

- [x] T004 [US1] `specs/030-unified-world/art.py`: hermit, whale, sleeping poses; outfits under their catalog ids (data-model.md `CornerItem.asset`)
- [x] T005 [US1] `companion_view.dart`, `gret_view.dart`, `friend_view.dart` (data-model.md `GretView.outfit`, `FriendSpecies`, `FriendView.asleep`)
- [x] T006 [US1] Replace `MascotView` everywhere; remove the style chooser and scope; update tests; commit

## Phase 3: US3 seas (P2)

- [x] T007 [US3] Redraw `lib/widgets/sea/sea_painter.dart`: eight places, day and night, clarity; tests; commit

## Phase 4: US4 screens without a board (P2)

- [X] T008 [US4] Desks, props, home and decorations (`art.py`, `mascot_at_desk.dart`, `gret_home.dart`); commit
- [X] T009 [US4] Café: both looks and furniture; commit
- [X] T010 [US4] Sea map: islands, fog, scenery and landmark drawings; commit
- [X] T011 [US4] Onboarding, quiz and distraction layer checked against the new style (no art change needed beyond T006: they draw only `CompanionView`, bubbles and theme tokens)

## Phase 5: Brand and cleanup

- [X] T012 Logo C for app icon, splash, web icons, reminder icon; commit
- [X] T013 Delete unused art, widgets and tokens; list them here; commit

  Deleted (128 files since phase 3, checked with `grep` for remaining references):
  - `assets/mascot/` (126 files): `flat/` 38, `soft/` 38, `gret/` 29, `outfits/` 10, and one body
    per classic species (crab, jellyfish, octopus, penguin, pufferfish, seahorse, starfish,
    turtle, whale). Done in T006.
  - `lib/widgets/mascot/mascot_view.dart`, `mascot_style_scope.dart` (T006).
  - `lib/widgets/app_logo.dart` and its test group, `assets/branding/logo.svg`.
  - Tokens: `AppSea.seaweedDark`, `AppMotion.tailWag`, `blink`, `blinkMinSeconds`,
    `blinkMaxSeconds`, café wallpaper tokens, mascot canvas tail and blink tokens, the old sea
    gradient tokens; the drawing-style strings.
  - Kept on purpose: parked widgets (ADR-0004) and tokens that were already unused before this
    spec; user data, including the stored drawing style.

## Phase 6: Verification

- [X] T014 Golden images light and dark (`test/goldens/world_golden_test.dart`: Gret, friends, outfits, seas); saved-data compatibility test (`test/world_saved_data_test.dart`)
- [X] T015 README, `docs/architecture/design-system.md`; light and dark screenshots of self-drawn screens outside git (`Claude outputs/030-screens/`, not committed)
- [X] T016 Gate (format, analyze, test), `flutter build web`, debug APK; record here

  2026-11-30: `dart format --set-exit-if-changed lib test` clean (263 files);
  `flutter analyze` "No issues found!"; `flutter test` 1048 passed; `flutter build web` and
  `flutter build apk --debug` succeeded. Debug APK installed over the old data on the emulator
  (`adb install -r`): Hôm nay, Góc của Gret (Tủ đồ, Linh vật) and the sea map showed the saved
  data in the new drawings; the squashed bunting in the café preview found there was fixed. Not
  run on the emulator: a focus session, onboarding, Reset Break (no Kotlin change) and the new
  launcher icon and splash.
