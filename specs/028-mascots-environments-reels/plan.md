# Implementation Plan: Mascots, Environments and Simple Reels

**Branch**: `feature/028-mascots-reels` | **Date**: 2026-11-30 | **Spec**: [spec.md](spec.md)

## Summary

Replace `GretSvg` with `GretView(state)` and add `FriendView(species)`; paint four environments
and give the Hôm nay band a day variant; turn the motivation step into a full-screen,
swipe-down-only dose with one button and a ReelsDone screen; restyle the distraction sheet; use
the new Gret in the guided tour and the native Reset Break screen. Amend ADR-0003 (new ADR-0015)
and the constitution (2.1.0).

## Technical Context

**Language/Version**: Dart ^3.13.7, Flutter 3.47.x; Kotlin (view and vector drawable)

**Primary Dependencies**: existing (flutter_svg, video_player). No new package.

**Storage**: none changed (same event types)

**Testing**: unit tests for `MotivationDose`; widget tests for the reel screen, ReelsDone,
mascots and environments in light and dark; native manual checklist on the emulator.

**Target Platform**: Android; web preview (swipe by mouse drag)

**Constraints**: `ReelRecommender` and the r6 pin untouched; at most 3 / 1 reels; motion only on
background layers, ≤ 6 s; no bitmaps; no accessories.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Scenario-driven | S1–S3 named. Swiping contradicts the 2.0.0 wording "no vertical feed": amended to 2.1.0 with ADR-0015 (lead approved 2026-11-30). The dose stays finite (≤ 3 / 1), no loop, no auto-advance between clips, no social element; one study entry per screen. | Pass after amendment (T002, before code) |
| II Privacy | Local only; no new data. | Pass |
| III Data | Event types unchanged; `motivation_skipped` keeps its meaning "started without finishing a clip". | Pass |
| IV Layered | Dose rules stay pure in `lib/services/motivation_dose.dart`; colours in `app_theme.dart`; strings in `app_strings.dart`. | Pass |
| V Verified | Gate after each group; Kotlin change → native checklist on the emulator, recorded. | Pass |
| VI Traceability | Spec, plan, tasks, ADR-0015, notes in specs 001/002, README and design docs. | Pass |
| VII Agents | Dependents listed below. | Pass |

## Dependents checked

- `GretSvg`: `today_screen`, `launch_overlay`, `summary_screen`, `achievements_screen`,
  `band_page`; tests `restyle_shared`, `today_sea`, `today_fullscreen`, `mascot_family`,
  `focus_screen`, `launch_overlay`, `restyle_focus/account/progress`.
- `NightBand`: `today_screen`, `band_page`, `ui.dart`; restyle tests.
- `MotivationDose`, `EndCardAction`, `ReelEndCard`: `motivation_screen`; tests
  `motivation_dose`, `motivation_screen`; flows tapping "Bỏ qua" in other tests.
- `GretGuardView`: `InterventionActivity` uses `remaining`, `restart`, `onBreath`,
  `animationsOn` (API kept).

## Project Structure

```text
assets/mascots/gret/            (existing) + assets/mascots/friends/ (8 SVGs)
lib/widgets/mascot/gret_view.dart, friend_view.dart        (gret_svg.dart removed)
lib/widgets/ui/sea_band.dart                               (night_band.dart renamed, day variant)
lib/widgets/environment/environment_scene.dart
lib/services/motivation_dose.dart
lib/screens/motivation_screen.dart
lib/widgets/reels_done_view.dart                           (reel_end_card.dart removed)
lib/widgets/focus_feedback.dart, tour/guided_tour_overlay.dart
android/app/src/main/res/drawable/gret_away.xml, kotlin/.../GretGuardView.kt
docs/decisions/0015-reels-swipe-within-bounded-dose.md, .specify/memory/constitution.md
```

## Complexity Tracking

None.
