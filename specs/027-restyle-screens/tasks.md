---
description: "Task list for 027 restyle existing screens"
---

# Tasks: New Look, Phase 2 — Restyle Existing Screens

**Input**: `specs/027-restyle-screens/` (spec, plan, research, data-model, contracts/screens.md)

**Tests**: requested (light/dark checks; widget tests for empty and loading states).

## Phase 1: Setup

- [x] T001 Copy the five `gret-*.svg` into `assets/mascots/gret/` and declare the folder in `pubspec.yaml` (research R1)
- [x] T002 [P] `lib/widgets/mascot/gret_svg.dart`: `GretSvg` with the mood → state mapping and bob (contracts/screens.md); unit test of the mapping in `test/restyle_shared_test.dart`
- [x] T003 [P] `lib/widgets/ui/night_band.dart`: `NightBand` (night palette in `lib/theme/app_theme.dart`), exported from `lib/widgets/ui/ui.dart`; widget test in `test/restyle_shared_test.dart`

## Phase 2: Group 1 — Splash + Skeleton (US5, US4)

- [x] T004 [US5] Restyle `lib/widgets/launch_overlay.dart`: night band, DisGret mark, loading arc; same timing and reduced-motion behaviour; keep `test/launch_overlay_test.dart` green
- [x] T005 [US4] Skeletons instead of spinners in `lib/screens/stats_screen.dart` (loading) and `lib/screens/blocked_apps_screen.dart` (loading); widget tests light/dark in `test/restyle_loading_test.dart`
- [x] T006 Commit group 1 (format, analyze, test)

## Phase 3: Group 2 — Hôm nay (US1) 🎯

- [x] T007 [US1] `lib/services/today_focus.dart` (`TodayFocus.from`, data-model.md `TodayFocus.minutes`, `TodayFocus.distractions`) with unit tests in `test/today_focus_test.dart`; `todayFocusProvider` in `lib/providers/app_providers.dart`
- [x] T008 [US1] Restyle `lib/screens/today_screen.dart`: NightBand header with GretSvg (tap talks), week strip as pill chips, three glass stat cards (D7), blue "Tiến độ hôm nay" card with segments, next-habit line, hold control (D6) and "Đổi kế hoạch" link, "Thói quen hôm nay" list, shortcuts at the bottom (D8); remove the plane route; keep tour keys and test keys
- [x] T009 [US1] Update tests that relied on removed parts; add light/dark tests for Hôm nay with habits and empty state in `test/restyle_today_test.dart`
- [x] T010 Commit group 2

## Phase 4: Group 3 — Focus (US2)

- [x] T011 [US2] `lib/widgets/session_plan_sheet.dart`: FocusSetup look (minute pill segments, glass goal card) (D3)
- [x] T012 [US2] `lib/screens/focus_screen.dart`: FocusRun look (sky backdrop, ring, two stat cards, glass pause/finish)
- [x] T013 [US2] `lib/screens/summary_screen.dart`: FocusDone look (GretSvg cheer, big minutes, stat cards, habit-done row, "Về trang chủ")
- [x] T014 [US2] Light/dark tests in `test/restyle_focus_test.dart`; commit group 3

## Phase 5: Group 4 — Thói quen + Tạo thói quen (US3)

- [x] T015 [US3] Habit cards (`lib/widgets/habit_today_card.dart`): glass card, icon tile, tick, 14-week heat map, streak and 14-week rate (D2); "Tổng thể" 14 weeks in `lib/screens/habits_screen.dart`; screen on the sky backdrop
- [x] T016 [US3] `lib/screens/habit_form_screen.dart`: glass inputs, pill segments, glass tiles (same fields)
- [x] T017 [US3] Light/dark tests incl. empty state in `test/restyle_habits_test.dart`; commit group 4

## Phase 6: Group 5 — Tiến độ + Thành tích (US4)

- [x] T018 [US4] `lib/screens/progress_screen.dart`, `report_screen.dart`, `stats_screen.dart`: glass stat cards, blue bars, glass chart cards on the sky backdrop; the clarity card (moved off Hôm nay, spec D7 correction)
- [x] T019 [US4] `lib/screens/achievements_screen.dart`: summary card with GretSvg, hexagon badges (still parked)
- [x] T020 [US4] Light/dark tests in `test/restyle_progress_test.dart`; commit group 5

## Phase 7: Group 6 — Cài đặt (US4)

- [x] T021 [US4] `lib/screens/settings_screen.dart`: account card, grouped glass cards with icon tiles and switches
- [x] T022 [US4] Light/dark test in `test/restyle_settings_test.dart`; commit group 6

## Phase 8: Group 7 — Đăng nhập / Đăng ký (US4)

- [x] T023 [US4] `lib/screens/sign_in_screen.dart`, `sign_up_screen.dart`: night band with logo and GretSvg, glass inputs, gradient button (same fields and actions)
- [x] T024 [US4] Light/dark tests in `test/restyle_account_test.dart`; commit group 7

## Phase 9: Group 8 — Reset Break colours (US5, last)

- [x] T025 [US5] `android/app/src/main/res/values/colors.xml` to the dark tokens (research R6); no layout or Kotlin logic change
- [x] T026 Commit group 8; remind the lead to uninstall the old app on the emulator and run the native checklist (2026-11-30: debug APK builds; native checklist run on 2026-11-30, see the commit 027-T026 follow-up; partial)

## Phase 10: Polish

- [x] T027 Update `docs/architecture/design-system.md` and `README.md` (demo script: Hôm nay layout, Gret SVG note)
- [x] T028 Full gate (format, analyze, test, `flutter build web`) and record results here. 2026-11-30: format 0 changed, analyze no issues, 990 tests passed, 18 goldens passed, `flutter build web` OK, `flutter build apk --debug` OK; native checklist partly run on the emulator (API 37), see commit message.

## Dependencies

Setup → G1 → G2 → G3 → G4 → G5 → G6 → G7 → G8 → Polish (lead's order; each group commits).
T002 and T003 can run in parallel.

## Implementation strategy

Each group is a self-contained, runnable commit with its task IDs.
