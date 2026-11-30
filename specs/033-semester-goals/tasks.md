---
description: "Task list for 033 term goals and milestones"
---

# Tasks: Term goals and milestones

**Input**: `specs/033-semester-goals/`  **Tests**: requested.

## Phase 0: Fixes carried from 031 and 032

- [x] T001 Readable selected quiz answers: container colours in `lib/theme/app_theme.dart`; `test/theme_contrast_test.dart`
- [x] T002 Countdown disc on the sea focus screen, `lib/screens/focus_screen.dart`; golden
- [x] T003 `ic_stat_disgret` redrawn as logo C; `test/brand_test.dart`
- [x] T004 ADR-0018 proposed and approved

  The green strip at the right edge of reels on the emulator is its video decoder and is not
  fixed: check on a real phone.

## Phase 1: Rules and data

- [x] T005 `lib/data/models/term.dart`, `milestone.dart` (data-model.md `Term.level`, `Subject.midWeight`, `Subject.daysPerWeek`, `Milestone.category`, `Milestone.provedByPhoto`), repositories, boxes; `test/term_data_test.dart` (FR-006)
- [x] T006 `lib/services/term_rules.dart`; `test/term_rules_test.dart` (FR-001)
- [x] T007 `lib/data/goal_rewards.dart`; `test/goal_rewards_test.dart` (FR-002, SC-002)
- [x] T008 `lib/providers/term_providers.dart`, rewards in `pearlsEarnedProvider`, sign-out warning; commit

## Phase 2: US1 and US2 screens

- [x] T009 [US1] Tiến độ cards, routes, `lib/screens/terms/` list and setup with plan (FR-004, FR-007)
- [x] T010 [US2] Midterm and final screens (FR-003)
- [x] T011 [US1] [US2] `test/term_flow_test.dart`; commit

## Phase 3: US3 milestones

- [x] T012 [US3] `image_picker`, `lib/screens/milestones/`; `test/milestone_flow_test.dart`; commit

## Phase 4: US4 reminders

- [x] T013 [US4] `lib/services/plan_reminders.dart`, scheduling, Diji setting; `test/plan_reminders_test.dart` (FR-005); commit

## Phase 5: Verification

- [x] T014 Goldens `test/goldens/goals_golden_test.dart` (SC-003); README, design-system, data-model docs
- [x] T015 Gate, web build, debug APK; record; commit
- [x] T016 Emulator check (part C of the request): fixes, Diji leftovers from 032-T014, term and milestone flows; record real results; commit (SC-001)

## T015 record (2026-11-30)

- `dart format --set-exit-if-changed lib test`: 0 of 310 files changed.
- `flutter analyze`: No issues found.
- `flutter test`: 1168 passed (Windows, goldens included).
- `flutter build web`: built. The screens were not opened in a browser.
- `flutter build apk --debug`: built. The merged manifest gained no permission from
  `image_picker` (its manifest declares none).
- Consistency check against the spec: the "deleted habit" edge case was missing and is now shown
  on the subject card (saved sessions still count).

## T016 record (emulator, 2026-11-30/12-01)

Emulator `Medium_Phone_API_37.0` (`-gpu host -memory 2048 -feature -HardwareDecoder`), debug APK
of 052eaff installed with `adb install -r`. App data backed up first. The clock was moved with
`cmd alarm set-time`, up to 2027-03-26.

Part A:
- Quiz: the selected answer is readable, light and dark.
- Night focus screen: "Thời gian còn lại" is readable on the disc; the water line stays faintly
  visible behind it, just above the label.
- Status bar: the reminder and Diji small icon is logo C in white. The notification shade shows
  the app icon (logo C). The Reset break small icon (`ic_stat_disgret`) was not seen: its silent
  notification has no status bar icon on this Android version (covered by `test/brand_test.dart`).
- Green strip at the right edge of a reel: still there on the emulator, as expected. Not checked
  on a real phone (none available).

Diji items left over from 032-T014:
- Dark mode (return sheet, clip, settings): checked.
- Direct tone: both notification texts and the sheet text checked.
- "Nghỉ có chủ đích" on the notification: starts a 5 minute break. "Xem 1 clip": opens Diji's
  one clip.
- "Hôm nay đừng nhắc nữa": confirmation shown, the next return used the older sheet, and a new
  session left for 55 s got the guard notification only.
- Quiet hours (23:14): 65 s away, no Diji notification; the return sheet still appeared.
- Notification permission denied: no notification, the return sheet still appeared; permission
  granted again afterwards.
- "Quay lại học" on a notification: not checked in this run.
- Diji settings with permission denied: not opened in this run.

Term goals and milestones (light: setup, midterm, milestone list and celebration; dark: final,
milestone form and celebration; dark setup and midterm only in the goldens):
- Setup: warning for 6.5 to 8.0 with suggestion 7.4,
  linked habit, project date, plan, start. Alarms set for 23/01, 06/02 and 20/03 at 18:00.
- The reminder fired after moving the clock, with the direct text; tapping it opened Tiến độ.
- Midterm 6.5 with target 8.0 asked for 9.0 in the final; lowered to 7.5; project marked.
- Final 7.8: confirm dialog, +10, +10, +30 = 50, "not enough sessions" remark (dark).
- Milestone with photo: blocked for 3 days, photo from the Android photo picker, +20, shown light
  and dark; deleting the photo kept the pearls. Pearl badge 27 to 97; data kept after a force stop.
- Not checked: "Chụp ảnh" (camera), the remark with enough sessions and the study-plan rewards
  (needs weeks of sessions; unit tests only), the sign-out warning (no account used), web in a
  browser.

Found and fixed here: screen readers announced the Diji drawing on the term screens as "Diji saw
you leave"; the drawing is now decoration there (widget test; not rechecked with TalkBack).

Afterwards: clock back to network time, light mode, the 11 data files and 7 preference files
restored and compared byte for byte, the new boxes, the picker preference and the test photo
removed. Demo mode is off again (restored data).
The final build with that fix was installed over the restored data and opens as before (27 pearls,
no demo banner). After the fix: format clean, analyze clean, 1168 tests passed, debug APK and web
built.
