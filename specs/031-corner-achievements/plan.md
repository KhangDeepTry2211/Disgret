# Implementation Plan: Gret corner and achievements in the new design

**Branch**: `feature/031-corner-achievements` | **Date**: 2026-11-30 | **Spec**: [spec.md](spec.md)

## Summary

Split Góc của Gret into "Gret của tôi" (`/gret-corner`) and "Cửa hàng"
(`/gret-corner/shop?tab=`), rebuild both with the shared widgets of specs 026/027, and restyle the
parked achievements screen. Providers, repositories, catalog and pearl rules are reused unchanged.

## Technical Context

**Language/Version**: Dart ^3.13.7, Flutter 3.47

**Primary Dependencies**: Riverpod 3, go_router, material_ui, flutter_svg (no new dependency)

**Storage**: Hive profile box, unchanged

**Testing**: flutter_test (unit, widget, Windows goldens)

**Target Platform**: Android; web for UI work

**Constraints**: offline; glass has the solid fallback of spec 026; animations respect
`MediaQuery.disableAnimations`

## Constitution Check

| Principle | Result |
|---|---|
| I Scenario scope | S3; one primary action per screen ("Vào cửa hàng", "Mua"); no social; achievements stay parked (ADR-0004) |
| II Privacy | nothing new stored or sent |
| III Data | stored keys, ids and rules unchanged; one pure helper `Achievements.progressOf` with tests |
| IV Layering | screens use providers only; tokens and `app_strings.dart` |
| V Verified | format, analyze, test, goldens; emulator catch-up check for spec 030 |
| VI Traceability | spec, plan, tasks, analyze; README updated; no new ADR (no data or architecture decision) |

## Structure

| File | Change |
|---|---|
| `lib/router/app_router.dart` | add `AppRoutes.gretShop` and `gretShopFor(tab)` |
| `lib/screens/gret_corner_screen.dart` | becomes "Gret của tôi" |
| `lib/screens/gret_shop_screen.dart` | new: the three tabs |
| `lib/widgets/corner/corner_status.dart` | state wording of an entry (pill kind and text) |
| `lib/widgets/corner/corner_widgets.dart` | cards, status pill, previews, filter chips |
| `lib/widgets/corner/corner_sheets.dart` | buy/use sheet and wardrobe sheet |
| `lib/widgets/ui/pearl.dart` | pearl icon and balance chip |
| `lib/screens/achievements_screen.dart` | summary card and nine rows |
| `lib/data/achievements.dart` | `progressOf(total, target)` |
| `lib/theme/app_theme.dart`, `lib/l10n/app_strings.dart` | tokens and text |

Dependents of the shared files: `AppRoutes.gretCorner` is pushed from `today_screen.dart` only
(unchanged). `gretCornerProvider` is read by the sea map, café, Today and account sync; its API does
not change.

## Phase artifacts

[research.md](research.md), [contracts/corner-ui.md](contracts/corner-ui.md),
[quickstart.md](quickstart.md). No data-model.md: no entity or field changes.
