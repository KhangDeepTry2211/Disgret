# Implementation Plan: New Look, Phase 2 — Restyle Existing Screens

**Branch**: `feature/027-restyle-screens` (from `feature/026-design-system`, not yet merged) |
**Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Restyle the 13 existing screens of the inventory with the spec 026 tokens and shared pieces, in 8
commit groups. New shared pieces needed by several screens: `NightBand` (night sky, stars, moon,
waves) and `GretSvg` (the round-whale SVGs, state from `MascotMood`). Two pure display helpers:
`TodayFocus` (minutes and distractions of today's sessions) and the 14-week window for habit cards.
Kotlin: only `colors.xml`.

## Technical Context

**Language/Version**: Dart ^3.13.7, Flutter stable 3.47.x; Kotlin resources (colours only)

**Primary Dependencies**: existing (Riverpod 3, go_router, flutter_svg 2.5.0, fl_chart). No new
package.

**Storage**: none changed

**Testing**: widget tests per group in light and dark (empty and loading states), unit tests for
`TodayFocus` and the 14-week helpers, existing suite kept green.

**Target Platform**: Android; web preview (`kIsWeb`, glass solid)

**Constraints**: no logic, route or model change; one study entry on Hôm nay; tour targets kept;
Gret SVGs only on restyled screens (D1).

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Scenario-driven | S1–S3 named; no new screen; no second study entry (summary keeps only "Về trang chủ"); no feed mechanics. Parked Achievements stays unreachable. | Pass |
| II Privacy | No network, no new data; sign-in/up keep email + password and the privacy notice. | Pass |
| III Data | No model or box change. | Pass |
| IV Layered | Screens read providers; `TodayFocus` is a pure function in `lib/services/`, exposed by one derived provider; colours from `app_theme.dart`; new strings in `app_strings.dart`. | Pass |
| V Verified | format/analyze/test after each group; Kotlin colours → native checklist on the emulator by the lead (no emulator run possible here; recorded as pending). | Pass (checklist pending) |
| VI Traceability | Spec, plan, tasks; README demo script and design-system doc updated; no ADR (visual change, ADR-0004 respected). | Pass |
| VII Agents | Dependents checked per group (below); edits outside scope reported in commits. | Pass |

## Dependents checked

- `today_screen.dart`: `test/today_*_test.dart`, `guided_tour_test.dart`, `widget_test.dart`,
  `farmly_style_test.dart`, `lively_buttons_test.dart` (finders by text, keys `today-sheet`,
  `today-start-bar`, `TourKeys`). Keys kept where tests rely on them.
- `habit_today_card.dart`, `habit_week_card.dart`, `habit_heat_map.dart`: `habits_screen`,
  `habit_detail_screen`, `habit_tracker_test.dart`.
- `launch_overlay.dart`: `launch_overlay_test.dart`, `app.dart`.
- `session_plan_sheet.dart`: Hôm nay; `today_*` tests.
- `colors.xml`: Kotlin `InterventionActivity` layouts only.

## Project Structure

```text
assets/mascots/gret/gret-{happy,cheer,calm-headphones,sleep,away}.svg  (copied from design/)
lib/widgets/ui/night_band.dart          NightBand
lib/widgets/mascot/gret_svg.dart        GretSvg + mood → state
lib/services/today_focus.dart           TodayFocus.from(sessions, today) (pure)
lib/providers/app_providers.dart        todayFocusProvider (derived, read-only)
lib/widgets/launch_overlay.dart         G1
lib/screens/stats_screen.dart, blocked_apps_screen.dart   G1 skeletons
lib/screens/today_screen.dart (+ streak_card, clarity_card untouched)    G2
lib/widgets/session_plan_sheet.dart, screens/focus_screen.dart, summary_screen.dart   G3
lib/screens/habits_screen.dart, widgets/habit_today_card.dart, habit_heat_map.dart,
  screens/habit_form_screen.dart          G4
lib/screens/progress_screen.dart, report_screen.dart, stats_screen.dart,
  achievements_screen.dart                G5
lib/screens/settings_screen.dart          G6
lib/screens/sign_in_screen.dart, sign_up_screen.dart   G7
android/app/src/main/res/values/colors.xml             G8
```

## Complexity Tracking

None.
