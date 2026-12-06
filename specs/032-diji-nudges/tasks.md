---
description: "Task list for 032 Diji nudges"
---

# Tasks: Diji nudges

**Input**: `specs/032-diji-nudges/`  **Tests**: requested.

## Phase 1: Foundational

- [x] T001 Flat Diji drawings in `assets/mascots/diji/`, `pubspec.yaml`, `lib/widgets/diji/diji_view.dart` (FR-009)
- [x] T002 Vietnamese copy for both tones in `lib/l10n/app_strings.dart`; tokens in `lib/theme/app_theme.dart` (FR-008)
- [x] T003 [P] `lib/data/models/diji_settings.dart` (data-model.md `DijiSettings.enabled`, `thresholdMinutes`, `tone`, `suggestClip`, `quietStart`, `quietEnd`, `mutedOn`), repository, phone-bound key in `lib/data/hive_boxes.dart`; `test/diji_settings_test.dart` (FR-006, SC-001)

## Phase 2: US1 Reminders (P1)

- [x] T004 [US1] `lib/services/diji_config.dart`, `lib/services/diji_rules.dart`, one test per rule in `test/diji_rules_test.dart` (FR-002, FR-003)
- [x] T005 [US1] `lib/services/local_notifications.dart`, `lib/services/diji_notifier.dart`; move `reminder_service.dart` to the shared plugin and its own id range
- [x] T006 [US1] `lib/providers/diji_providers.dart` controller fed by leave, return, break, intervention, finish; wire `lib/app.dart`; `test/diji_flow_test.dart` (FR-001, FR-004, FR-007); commit

## Phase 3: US2 and US3 Return (P1, P2)

- [x] T007 [US2] Return sheet in `lib/widgets/diji/diji_sheet.dart`, takeover in `lib/app.dart`
- [x] T008 [US3] `ReelRecommender` without pins, chosen reel in `motivation_screen.dart`, `diji_pick_screen.dart`, `diji_back_screen.dart`, routes, milestone (FR-005)
- [x] T009 [US2] [US3] Widget tests of the flows in `test/diji_flow_test.dart`; commit

## Phase 4: US4 Settings (P2)

- [x] T010 [US4] `lib/screens/diji_settings_screen.dart`, row in `settings_screen.dart`, Android-only parts hidden elsewhere; tests; commit

## Phase 5: Verification

- [x] T011 Light and dark goldens in `test/goldens/diji_golden_test.dart` (DijiView, sheet, pick, back, settings) (SC-002)
- [x] T012 README, `docs/architecture/design-system.md`, `docs/architecture/data-model.md`
- [x] T013 Gate (format, analyze, test), `flutter build web`, debug APK; record; commit
  2026-11-30: `dart format --set-exit-if-changed lib test` clean (285 files);
  `flutter analyze` "No issues found!"; `flutter test` 1100 passed; `flutter build web` and
  `flutter build apk --debug` succeeded. The web build was not opened in a browser.
- [x] T014 Emulator check (quickstart.md step 2); record real results; commit (SC-003)

  2026-11-30, 21:57-22:05, emulator-5554 (API 37, `-memory 2048 -gpu host -feature
  -HardwareDecoder`), `adb install -r`, light theme. Settings: threshold 2 minutes, quiet hours
  moved to 23:00 for the run, demo mode on. Left to the Clock app (not a blocked app) with the
  Reset break service running.

  | Item | Result |
  |---|---|
  | Settings: threshold, quiet hours picker, permission shown as granted | pass |
  | Nudge 1 (about 40 s) with "Quay lại học" and "Nghỉ có chủ đích" | pass |
  | Nudge 2 (about 100 s later), clip suggestion | pass |
  | Opening the app: notifications removed, Diji sheet | pass |
  | "Xem 1 clip" → clip screen → clip → "Vào học thôi" → return screen → "Để sau" | pass |
  | Nudge 3, tapped "Quay lại học": return screen, no sheet on top | pass |
  | After three: no further notification | pass |
  | Demo mode and Diji settings afterwards | profile restored from the backup taken before the run: demo mode **off**, Diji settings at defaults |

  Found and fixed: the lamp glow was cut flat at the top of the drawing (the fixed build passed the
  gate and was installed, not looked at again on the emulator).

  Observations, not changed: this library has few after-distraction clips, so the clip screen often
  has no reason of the student's to name; the return screen counts every distraction recorded today;
  the notification shade still drew the old app icon while the launcher shows logo C (cause not
  checked); the Reset break status bar icon `ic_stat_disgret` is still the old one.

  **Not checked** on the emulator: dark theme, the direct tone, the "Xem 1 clip" and "Nghỉ có chủ
  đích" notification buttons, "Hôm nay đừng nhắc nữa", silence in quiet hours, a refused
  permission, delivery without the Reset break service (fallback alarm), real waits without demo
  mode, the five-minute praise, and study reminders after this change.

  Final gate after the fix: format clean, analyze "No issues found!", 1100 tests passed,
  `flutter build web` and debug APK succeeded.

