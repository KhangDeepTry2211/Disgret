# Implementation Plan: One World — New Mascots and Scenery

**Branch**: `feature/030-unified-world` | **Date**: 2026-11-30 | **Spec**: [spec.md](spec.md)

## Summary

Draw every mascot with the round Gret or a flat friend (new `CompanionView`), redraw all scenery
(sea, map, café, desk, home, onboarding, quiz) in the Environments style, switch the brand art to
logo C, and delete the old art. Graphics only: catalog ids, prices, rules and saved data stay.

## Technical Context

**Language/Version**: Dart ^3.13.7, Flutter 3.47.x; Android resources for the reminder icon

**Primary Dependencies**: existing (`flutter_svg`; dev: `flutter_launcher_icons`,
`flutter_native_splash`). No new package.

**Storage**: unchanged (Hive profile box keys of spec 004/020/021)

**Testing**: widget tests per changed screen; golden images (light and dark) for Gret, friends,
outfits and each sea; saved-data compatibility test.

**Target Platform**: Android; web preview

**Constraints**: SVG drawings and `CustomPainter` only, no large bitmap; motion limited and off
with "remove animations".

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Scenario-driven | One companion across S1–S3; no new feature, no new entry into a session. | Pass |
| II Privacy | No data, permission or network change. | Pass |
| III Data | No stored value changes; the drawing-style key stays and is not read by the UI. | Pass |
| IV Layered | Mood-to-state mapping stays pure; colours in `app_theme.dart`; strings in `app_strings.dart`. | Pass |
| V Verified | Gate after each group; goldens; emulator only with the 028-T017 boot options. | Pass |
| VI Traceability | Spec, research, plan, tasks, ADR-0016, README and design docs. | Pass |
| VII Agents | Dependents listed below. | Pass |

## Structure

| Path | Change |
|---|---|
| `specs/030-unified-world/art.py` | Generates the self-drawn SVGs (friends, outfits, scene, map) |
| `lib/widgets/mascot/companion_view.dart` | New: Gret or friend for a species and mood |
| `lib/widgets/mascot/gret_view.dart`, `friend_view.dart` | Outfit layers; sleeping pose; two more friends |
| `lib/widgets/mascot/mascot_view.dart`, `mascot_style_scope.dart` | Deleted |
| `lib/widgets/mascot/mascot_look.dart` | Keeps mood labels and speech lines only |
| `lib/widgets/sea/*`, `lib/widgets/cafe/*`, `lib/widgets/mascot/mascot_at_desk.dart` | Redrawn |
| `lib/theme/app_theme.dart` | Scene palettes; unused tokens removed |
| `assets/mascots/{friends,outfits}/`, `assets/scene/`, `assets/map/` | New drawings |
| `assets/mascot/` | Deleted |
| `assets/branding/`, `assets/launcher/`, `web/`, Android icons | Logo C |

Dependents of the changed components: `app.dart`, `focus_screen`, `onboarding_screen`,
`quiz_question_view`, `gret_corner_screen`, `sea_map_screen`, `today_screen`,
`gret_corner_providers` and the tests named in research R1.
