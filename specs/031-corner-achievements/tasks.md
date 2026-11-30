---
description: "Task list for 031 Gret corner and achievements"
---

# Tasks: Gret corner and achievements

**Input**: `specs/031-corner-achievements/`  **Tests**: requested.

## Phase 1: Foundational

- [x] T001 Tokens in `lib/theme/app_theme.dart` and text in `lib/l10n/app_strings.dart` for the contract in `contracts/corner-ui.md`
- [x] T002 [P] Pearl icon and balance chip in `lib/widgets/ui/pearl.dart`, exported by `lib/widgets/ui/ui.dart`
- [x] T003 Entry state wording in `lib/widgets/corner/corner_status.dart`; cards, pill, preview box and chips in `lib/widgets/corner/corner_widgets.dart` (FR-004)

## Phase 2: US2 Shop (P1)

- [x] T004 [US2] Buy and use sheet in `lib/widgets/corner/corner_sheets.dart` (FR-005)
- [x] T005 [US2] `lib/screens/gret_shop_screen.dart` with the three tabs; route in `lib/router/app_router.dart` (FR-002, FR-006)

## Phase 3: US1 Gret của tôi (P1)

- [x] T006 [US1] Rewrite `lib/screens/gret_corner_screen.dart`; wardrobe sheet in `corner_sheets.dart` (FR-002, FR-003)
- [x] T007 [US1] [US2] Widget tests in `test/gret_corner_screen_test.dart`: enough and short pearls, double tap, balance never negative, one outfit per position, wardrobe wear and take off, earlier saved data, four taps, small phone; update other tests that use the old layout; commit

## Phase 4: US3 Achievements (P2)

- [x] T008 [US3] `Achievements.progressOf` in `lib/data/achievements.dart` with tests in `test/achievements_test.dart` or `test/report_screens_test.dart`
- [x] T009 [US3] Restyle `lib/screens/achievements_screen.dart`; update `test/restyle_progress_test.dart` and the achievements goldens; remove unused tokens; commit

## Phase 5: Verification

- [x] T010 Light and dark goldens in `test/goldens/corner_golden_test.dart` (Gret của tôi, three tabs, both sheet states) and compare them with the boards
- [x] T011 `README.md` (demo script, decomposition map), `docs/architecture/design-system.md`, `docs/architecture/parked-features.md` if wording changed
- [ ] T012 Gate (format, analyze, test), `flutter build web`, debug APK; record here; commit
- [ ] T013 Emulator catch-up for spec 030 (`-gpu host -memory 2048 -feature -HardwareDecoder`, `adb install -r`): full focus session; onboarding; Reset break → intervention → Reels → back to study; app icon and splash. Record real results here, "not checked" for what could not be checked; commit
